import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Reads the monitors, holds the unsaved draft, and saves layouts to
// ~/.config/qreep/displays.json. It never sets a monitor rule itself: applying
// means writing that file and reloading Hyprland, so modules/monitors.lua stays
// the only thing that decides. See README.md for why.
Scope {
    id: rootDisplaysService

    required property QtObject theme
    readonly property QtObject t: theme.modules.displays
    property var monitors: []
    property var draft: []
    // Repeaters use these, and they change only when the set does: replacing
    // a model mid-drag would destroy the card under the pointer.
    property var enabledNames: []
    property var offNames: []
    readonly property var draftEnabled: draft.filter(monitor => monitor.enabled)
    readonly property var draftBounds: boundsOf(draftEnabled)
    readonly property bool dirty: signatureOf(draft) !== signatureOf(monitors)
    property string profile: ""
    property string errorText: ""
    property bool refreshQueued: false
    property var savedData: ({ version: 1, layouts: [] })
    property bool savedDataValid: true
    property bool trialChecked: false
    property bool confirming: false
    property int secondsLeft: 0
    property var pendingLayouts: []
    property var rollbackLayouts: []
    property string currentLid: ""
    property var afterLid: null
    readonly property var scopeLayouts: savedData.layouts.filter(layout => inScope(layout))
    readonly property var activeLayout: activeIn(savedData.layouts)
    // The list every switcher shows: window chips, pill popup, Orbit.
    readonly property var profileChoices: buildProfileChoices()
    property string identifyName: ""
    readonly property string builtInId: "built-in"
    readonly property string profilePath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/hypr-monitor-profile-qreep.json"
    readonly property string layoutsPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/qreep/displays.json"

    // Not only while the window is open: Orbit and the pill ask at any time.
    Component.onCompleted: refresh()

    onDraftChanged: {
        const enabled = draft.filter(monitor => monitor.enabled).map(monitor => monitor.name);
        const off = draft.filter(monitor => !monitor.enabled).map(monitor => monitor.name);

        if (JSON.stringify(enabled) !== JSON.stringify(enabledNames))
            enabledNames = enabled;

        if (JSON.stringify(off) !== JSON.stringify(offNames))
            offNames = off;
    }

    Process {
        id: monitorsRunner

        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            id: monitorsStdout

            waitForEnd: true
        }
        onExited: exitCode => rootDisplaysService.applyMonitorsOutput(monitorsStdout.text, exitCode)
    }

    // The same check monitors.lua makes, so both sides pick the same layout.
    Process {
        id: lidRunner

        command: ["sh", "-c", "grep -qi closed /proc/acpi/button/lid/*/state 2>/dev/null && printf closed || printf open"]
        stdout: StdioCollector {
            id: lidStdout

            waitForEnd: true
        }
        onExited: {
            rootDisplaysService.currentLid = lidStdout.text.trim();

            const action = rootDisplaysService.afterLid;

            rootDisplaysService.afterLid = null;
            if (action)
                action();
        }
    }

    FileView {
        id: profileFile

        path: rootDisplaysService.profilePath
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: rootDisplaysService.applyProfileText(text())
        onLoadFailed: rootDisplaysService.profile = ""
    }

    FileView {
        id: layoutsFile

        path: rootDisplaysService.layoutsPath
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: rootDisplaysService.applySavedText(text())
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                rootDisplaysService.savedData = { version: 1, layouts: [] };
                rootDisplaysService.savedDataValid = true;
            }
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (/^monitor(added|removed)|^configreloaded/.test(event.name))
                refreshDebounce.restart();
        }
    }

    Timer {
        id: refreshDebounce

        interval: rootDisplaysService.t.refreshDebounce
        repeat: false
        onTriggered: rootDisplaysService.refresh()
    }

    Timer {
        id: countdown

        interval: 1000
        repeat: true
        onTriggered: {
            rootDisplaysService.secondsLeft -= 1;
            if (rootDisplaysService.secondsLeft <= 0)
                rootDisplaysService.revert();
        }
    }

    Timer {
        id: identifyTimer

        interval: rootDisplaysService.t.identifyDuration
        repeat: false
        onTriggered: rootDisplaysService.identifyName = ""
    }

    function refresh() {
        if (!lidRunner.running)
            lidRunner.running = true;

        if (monitorsRunner.running) {
            refreshQueued = true;
            return;
        }

        monitorsRunner.running = true;
    }

    function applyMonitorsOutput(text, exitCode) {
        if (exitCode !== 0) {
            errorText = "hyprctl monitors failed with exit code " + exitCode;
        } else {
            try {
                const wasDirty = dirty;
                const next = JSON.parse(text).map(normalizeMonitor).sort((a, b) => a.x - b.x);
                const sameScreens = JSON.stringify(next.map(monitor => monitor.name)) === JSON.stringify(monitors.map(monitor => monitor.name));

                monitors = next;
                errorText = "";

                // Unsaved edits survive a refresh, unless the screens changed.
                if (!wasDirty || confirming || !sameScreens || draft.length === 0)
                    discard();
            } catch (error) {
                errorText = "Could not read hyprctl output: " + error;
            }
        }

        if (refreshQueued) {
            refreshQueued = false;
            refresh();
        }
    }

    function applyProfileText(text) {
        try {
            profile = String(JSON.parse(text).profile || "");
        } catch (error) {
            profile = "";
        }
    }

    function applySavedText(text) {
        try {
            const data = JSON.parse(text);

            if (!data || !Array.isArray(data.layouts))
                throw new Error("no layouts list");

            savedData = data;
            savedDataValid = true;

            if (!trialChecked) {
                trialChecked = true;
                Qt.callLater(recoverTrial);
            }
        } catch (error) {
            savedDataValid = false;
        }
    }

    // Qreep restarted during a countdown: the layout is applied and nobody is
    // asking about it. Pick the question back up, or go back if time ran out.
    function recoverTrial() {
        const trial = savedData.layouts.find(layout => layout.trialUntil);

        if (!trial || confirming)
            return;

        const left = trial.trialUntil - t.trialGraceSeconds - Math.floor(Date.now() / 1000);

        pendingLayouts = plainLayouts();
        rollbackLayouts = trial.rollback || pendingLayouts.filter(layout => layout.name !== trial.name);
        confirming = true;

        if (trial.trialUntil <= Math.floor(Date.now() / 1000)) {
            revert();
            return;
        }

        secondsLeft = Math.max(left, t.confirmMinimumSeconds);
        countdown.restart();
    }

    function normalizeMonitor(raw) {
        const mode = raw.width + "x" + raw.height + "@" + Number(raw.refreshRate).toFixed(2);
        const modes = (raw.availableModes || []).map(item => String(item).replace(/Hz$/, ""));

        if (modes.indexOf(mode) === -1)
            modes.unshift(mode);

        return withGeometry({
            name: String(raw.name || ""),
            label: displayLabel(raw),
            description: String(raw.description || ""),
            internal: String(raw.name || "").indexOf("eDP") === 0,
            refreshRate: Number(raw.refreshRate),
            x: Number(raw.x),
            y: Number(raw.y),
            scale: Number(raw.scale) > 0 ? Number(raw.scale) : 1,
            transform: Number(raw.transform),
            enabled: !raw.disabled,
            focused: !!raw.focused,
            mode,
            modes
        });
    }

    // Monitors are laid out in logical size: pixels over scale, swapped when
    // rotated. Odd Wayland transforms are the 90 and 270 degree ones.
    function withGeometry(monitor) {
        const match = String(monitor.mode).match(/^(\d+)x(\d+)/);
        const pixelWidth = match ? Number(match[1]) : 0;
        const pixelHeight = match ? Number(match[2]) : 0;
        const rotated = monitor.transform % 2 === 1;
        const scaledWidth = Math.round(pixelWidth / monitor.scale);
        const scaledHeight = Math.round(pixelHeight / monitor.scale);

        return Object.assign({}, monitor, {
            pixelWidth,
            pixelHeight,
            logicalWidth: rotated ? scaledHeight : scaledWidth,
            logicalHeight: rotated ? scaledWidth : scaledHeight
        });
    }

    function displayLabel(raw) {
        const name = String(raw.name || "");
        const model = String(raw.model || "").trim();
        const brand = String(raw.make || "").trim().split(" ")[0];

        if (name.indexOf("eDP") === 0)
            return "Built-in display";

        if (model.length === 0)
            return String(raw.description || name);

        return model.toLowerCase().indexOf(brand.toLowerCase()) !== -1 ? model : (brand + " " + model).trim();
    }

    function boundsOf(list) {
        if (list.length === 0)
            return { minX: 0, minY: 0, width: 0, height: 0 };

        const minX = Math.min(...list.map(monitor => monitor.x));
        const minY = Math.min(...list.map(monitor => monitor.y));
        const maxX = Math.max(...list.map(monitor => monitor.x + monitor.logicalWidth));
        const maxY = Math.max(...list.map(monitor => monitor.y + monitor.logicalHeight));

        return { minX, minY, width: maxX - minX, height: maxY - minY };
    }

    // Positions count relative to the layout's corner: sliding the whole
    // arrangement sideways is not a change.
    function signatureOf(list) {
        const bounds = boundsOf(list.filter(monitor => monitor.enabled));

        return JSON.stringify(list.map(monitor => [monitor.name, monitor.enabled, monitor.mode, monitor.scale, monitor.transform,
            monitor.enabled ? monitor.x - bounds.minX : 0, monitor.enabled ? monitor.y - bounds.minY : 0]));
    }

    function monitorNamed(name) {
        return draft.find(monitor => monitor.name === name) || null;
    }

    function discard() {
        draft = monitors.map(monitor => Object.assign({}, monitor));
    }

    function updateDraft(name, changes) {
        draft = draft.map(monitor => monitor.name === name ? withGeometry(Object.assign({}, monitor, changes)) : monitor);
    }

    // A new size can overlap or detach from the neighbours; settle it again.
    function changeAndResnap(name, changes) {
        updateDraft(name, changes);

        const monitor = monitorNamed(name);

        if (monitor && monitor.enabled)
            dragTo(name, monitor.x, monitor.y);
    }

    function setMode(name, mode) {
        changeAndResnap(name, { mode });
    }

    function setScale(name, scale) {
        changeAndResnap(name, { scale: Number(scale) });
    }

    function setTransform(name, transform) {
        changeAndResnap(name, { transform });
    }

    function setEnabled(name, on) {
        if (!on && draftEnabled.length === 1 && draftEnabled[0].name === name)
            return;

        const bounds = draftBounds;

        updateDraft(name, on ? { enabled: true, x: bounds.minX + bounds.width, y: bounds.minY } : { enabled: false });
    }

    function dragTo(name, rawX, rawY) {
        const monitor = monitorNamed(name);

        if (!monitor)
            return;

        const spot = snapPosition(monitor, rawX, rawY);

        if (spot)
            updateDraft(name, spot);
    }

    function alignAxis(raw, size, otherStart, otherSize) {
        const snaps = [otherStart, otherStart + otherSize - size, otherStart + (otherSize - size) / 2];
        const nearest = snaps.reduce((best, value) => Math.abs(value - raw) < Math.abs(best - raw) ? value : best);

        if (Math.abs(nearest - raw) <= t.snapDistance)
            return Math.round(nearest);

        return Math.round(Math.max(otherStart - size + 1, Math.min(otherStart + otherSize - 1, raw)));
    }

    // The nearest free spot that shares an edge with another monitor, so a
    // layout cannot end up with gaps or overlaps.
    function snapPosition(monitor, rawX, rawY) {
        const others = draftEnabled.filter(other => other.name !== monitor.name);

        if (others.length === 0)
            return { x: Math.round(rawX), y: Math.round(rawY) };

        const width = monitor.logicalWidth;
        const height = monitor.logicalHeight;
        const overlaps = spot => others.some(other => spot.x < other.x + other.logicalWidth && spot.x + width > other.x && spot.y < other.y + other.logicalHeight && spot.y + height > other.y);
        let best = null;
        let bestDistance = Infinity;

        for (let index = 0; index < others.length; index++) {
            const other = others[index];
            const alignedY = alignAxis(rawY, height, other.y, other.logicalHeight);
            const alignedX = alignAxis(rawX, width, other.x, other.logicalWidth);
            const spots = [
                { x: other.x - width, y: alignedY },
                { x: other.x + other.logicalWidth, y: alignedY },
                { x: alignedX, y: other.y - height },
                { x: alignedX, y: other.y + other.logicalHeight }
            ];

            for (let spotIndex = 0; spotIndex < spots.length; spotIndex++) {
                const spot = spots[spotIndex];
                const distance = Math.pow(spot.x - rawX, 2) + Math.pow(spot.y - rawY, 2);

                if (distance < bestDistance && !overlaps(spot)) {
                    best = spot;
                    bestDistance = distance;
                }
            }
        }

        return best;
    }

    function identify(name) {
        const monitor = monitorNamed(name);

        if (!monitor || !monitor.enabled)
            return;

        identifyName = name;
        identifyTimer.restart();
    }

    function sameScreens(left, right) {
        const a = left.slice().sort();
        const b = right.slice().sort();

        return JSON.stringify(a) === JSON.stringify(b);
    }

    function connectedExternals() {
        return monitors.filter(monitor => !monitor.internal).map(monitor => monitor.description);
    }

    // A profile belongs to one set of external screens and one lid state.
    function inScope(layout) {
        return layout.lid === currentLid && sameScreens(layout.connected || [], connectedExternals());
    }

    // No active layout means the built-in profile from monitors.lua applies.
    // First match, in file order, the same as Lua picks it.
    function activeIn(layouts) {
        return layouts.find(layout => inScope(layout) && layout.active !== false) || null;
    }

    function plainEntry(entry) {
        const copy = Object.assign({}, entry);

        delete copy.trialUntil;
        delete copy.previous;
        delete copy.rollback;

        return copy;
    }

    function plainLayouts() {
        return savedData.layouts.map(plainEntry);
    }

    function uniqueName(base, taken) {
        let name = base;

        for (let number = 2; taken.indexOf(name) !== -1; number++)
            name = base + " " + number;

        return name;
    }

    function validNewName(name) {
        const trimmed = String(name || "").trim();

        return trimmed.length > 0 && trimmed.toLowerCase() !== builtInId && !scopeLayouts.some(layout => layout.name === trimmed);
    }

    function withActive(layouts, name) {
        return layouts.map(layout => inScope(layout) ? Object.assign({}, layout, { active: layout.name === name }) : layout);
    }

    function draftMonitors() {
        const bounds = draftBounds;

        return draft.map(monitor => ({
            description: monitor.description,
            enabled: monitor.enabled,
            mode: monitor.mode,
            x: monitor.enabled ? monitor.x - bounds.minX : 0,
            y: monitor.enabled ? monitor.y - bounds.minY : 0,
            scale: monitor.scale,
            transform: monitor.transform
        }));
    }

    function newEntry(name) {
        return { name, active: true, lid: currentLid, connected: connectedExternals(), monitors: draftMonitors() };
    }

    // Reads the lid first, so the layout lands under the state Lua will see.
    function whenReady(action) {
        if (confirming)
            return;

        if (!savedDataValid) {
            errorText = layoutsPath + " is not valid JSON. Not touching it.";
            return;
        }

        afterLid = action;

        if (!lidRunner.running)
            lidRunner.running = true;
    }

    function applyDraft() {
        if (!dirty)
            return;

        whenReady(() => {
            const layouts = plainLayouts();
            const active = activeIn(layouts);

            if (active) {
                commit(layouts.map(layout => layout === active ? Object.assign({}, layout, { monitors: draftMonitors() }) : layout));
                return;
            }

            const name = uniqueName("Custom", layouts.filter(inScope).map(layout => layout.name));

            commit(withActive(layouts.concat(newEntry(name)), name));
        });
    }

    function saveAs(rawName) {
        const name = String(rawName || "").trim();

        whenReady(() => {
            if (validNewName(name))
                commit(withActive(plainLayouts().concat(newEntry(name)), name));
        });
    }

    // Empty name: back to the built-in profile.
    function activate(name) {
        whenReady(() => {
            discard();
            commit(withActive(plainLayouts(), name));
        });
    }

    function rename(oldName, rawName) {
        const name = String(rawName || "").trim();

        whenReady(() => {
            if (validNewName(name))
                commit(plainLayouts().map(layout => inScope(layout) && layout.name === oldName ? Object.assign({}, layout, { name }) : layout));
        });
    }

    function remove(name) {
        whenReady(() => commit(plainLayouts().filter(layout => !(inScope(layout) && layout.name === name))));
    }

    // Saves the list. Only a change to what is on screen needs the countdown;
    // renaming or adding an inactive profile just writes the file.
    function commit(finalLayouts) {
        const before = plainLayouts();
        const was = activeIn(before);
        const now = activeIn(finalLayouts);
        const sameOnScreen = was === null ? now === null : now !== null && JSON.stringify(was.monitors) === JSON.stringify(now.monitors);

        if (sameOnScreen) {
            writeLayouts(finalLayouts);
            return;
        }

        const written = finalLayouts.map(layout => {
            if (layout !== now)
                return layout;

            const trial = Object.assign({}, layout, {
                trialUntil: Math.floor(Date.now() / 1000) + t.confirmSeconds + t.trialGraceSeconds,
                rollback: before
            });

            // What Lua falls back to if nobody is left to answer the prompt.
            if (was)
                trial.previous = was;

            return trial;
        });

        pendingLayouts = finalLayouts;
        rollbackLayouts = before;
        writeLayouts(written);
        secondsLeft = t.confirmSeconds;
        confirming = true;
        countdown.restart();
        reloadHyprland();
    }

    // Built-in first: the profile monitors.lua picks when nothing saved is on.
    function buildProfileChoices() {
        const builtInActive = activeLayout === null;
        const builtIn = {
            id: builtInId,
            name: "",
            text: builtInActive && profile.length > 0 ? "Built-in: " + profile : "Built-in",
            active: builtInActive
        };

        return [builtIn].concat(scopeLayouts.map(layout => ({
            id: layout.name,
            name: layout.name,
            text: layout.name,
            active: !builtInActive && activeLayout.name === layout.name
        })));
    }

    // For IPC. Returns what happened, because the caller has no window to look at.
    function activateProfile(id) {
        const choice = profileChoices.find(item => item.id === String(id).trim());

        if (!choice)
            return "no profile called " + id + " for these screens";

        if (confirming)
            return "a countdown is already running";

        if (choice.active)
            return choice.text + " is already active";

        activate(choice.name);

        return "switching to " + choice.text;
    }

    function nextProfile() {
        if (profileChoices.length < 2)
            return "no other profile for these screens";

        const index = profileChoices.findIndex(item => item.active);

        return activateProfile(profileChoices[(index + 1) % profileChoices.length].id);
    }

    // Orbit: "itemsFrom": { "ipc": ["qreep-displays", "orbitProfiles"] }
    function orbitProfiles() {
        return JSON.stringify(profileChoices.map(item => ({
            name: item.text,
            active: item.active,
            ipc: ["qreep-displays", "activate", item.id]
        })));
    }

    function writeLayouts(layouts) {
        savedData = Object.assign({}, savedData, { version: 1, layouts });
        layoutsFile.setText(JSON.stringify(savedData, null, 2) + "\n");
    }

    function reloadHyprland() {
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    function keep() {
        if (!confirming)
            return;

        countdown.stop();
        confirming = false;
        writeLayouts(pendingLayouts);
        refresh();
    }

    function revert() {
        if (!confirming)
            return;

        countdown.stop();
        confirming = false;
        writeLayouts(rollbackLayouts);
        reloadHyprland();
    }
}
