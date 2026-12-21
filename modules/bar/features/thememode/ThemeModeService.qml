import QtQuick
import Quickshell
import Quickshell.Io
import "../../../../core" as Core

// Qreep's side of `spore mode`: is the desktop dark or light, which light/dark
// pairs exist, and "switch, please". Unclaimed Bloom does the switching.
//
// The switch runs detached, in a systemd user unit of its own. Planting rewrites
// Qreep's own colour file, Quickshell reloads, and a child Process would die
// halfway through the desktop. Progress comes from the bloom state file instead,
// which also catches wildpaper's runs: the pill dims for any replant.
QtObject {
    id: rootThemeModeService

    property QtObject log
    property string command: "spore"
    property string cacheDir: Quickshell.env("HOME") + "/.cache/unclaimed-bloom"
    // How long a request may wait for its plant before the pill stops waiting.
    property int requestTimeout: 240000

    property string profile: ""
    // dark | light; empty when the saved profile is not part of a pair.
    property string mode: ""
    property string counterpart: ""
    // [{ dark, light, current, label, detail }], from `spore mode pairs --json`.
    property var pairs: []
    property bool planting: false
    // What was just asked for ("light", "dark" or a composition), until its plant ends.
    property string requested: ""
    property double requestedAt: 0
    property string error: ""

    readonly property bool known: mode.length > 0
    readonly property bool busy: requested.length > 0 || planting
    readonly property bool canToggle: known && counterpart.length > 0 && !busy

    signal pulseRequested
    // The bar owns the popup; the service only asks for it (IPC).
    signal popupToggleRequested

    readonly property Core.Log fallbackLog: Core.Log {}

    readonly property FileView profileFile: FileView {
        path: rootThemeModeService.cacheDir + "/current-profile"
        preload: true
        watchChanges: true

        onLoaded: rootThemeModeService.refresh()
        onFileChanged: reload()
        onTextChanged: rootThemeModeService.refresh()
    }

    readonly property FileView stateFile: FileView {
        path: rootThemeModeService.cacheDir + "/state.json"
        preload: true
        watchChanges: true

        onLoaded: rootThemeModeService.loadState(text())
        onFileChanged: reload()
        onTextChanged: rootThemeModeService.loadState(text())
    }

    readonly property Process pairsRunner: Process {
        id: pairsRunner

        command: [rootThemeModeService.command, "mode", "pairs", "--json"]

        stdout: StdioCollector {
            id: pairsStdout

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: pairsStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => rootThemeModeService.applyPairs(pairsStdout.text, pairsStderr.text, exitCode)
    }

    readonly property Timer requestTimer: Timer {
        interval: rootThemeModeService.requestTimeout
        repeat: false
        onTriggered: {
            if (rootThemeModeService.requested.length > 0) {
                rootThemeModeService.error = "No plant finished within " + Math.round(interval / 1000) + " s of the switch. "
                    + "See: journalctl --user -u 'qreep-mode-*'";
                rootThemeModeService.warn(rootThemeModeService.error);
                rootThemeModeService.requested = "";
            }
        }
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-thememode"

        function toggle(): string {
            return rootThemeModeService.toggle();
        }

        function dark(): string {
            return rootThemeModeService.switchTo("dark");
        }

        function light(): string {
            return rootThemeModeService.switchTo("light");
        }

        function refresh(): void {
            rootThemeModeService.refresh();
            rootThemeModeService.pulseRequested();
        }

        function state(): string {
            return JSON.stringify({
                profile: rootThemeModeService.profile,
                mode: rootThemeModeService.mode,
                counterpart: rootThemeModeService.counterpart,
                busy: rootThemeModeService.busy,
                error: rootThemeModeService.error
            });
        }

        function togglePopup(): void {
            rootThemeModeService.popupToggleRequested();
        }
    }

    function refresh() {
        if (!pairsRunner.running)
            pairsRunner.running = true;
    }

    function applyPairs(stdoutText, stderrText, exitCode) {
        if (exitCode !== 0) {
            error = command + " mode pairs failed: " + (String(stderrText || "").trim() || "exit " + exitCode);
            warn(error);
            return;
        }
        try {
            const data = JSON.parse(String(stdoutText || "").trim());
            const current = String(data.current || "");
            const list = (data.pairs || []).map(pair => ({
                        dark: pair.dark,
                        light: pair.light,
                        current: pair.current || "",
                        label: pairLabel(pair.dark, pair.light),
                        detail: pairDetail(pair.dark, pair.light)
                    }));
            const mine = list.find(pair => pair.current.length > 0);

            profile = current;
            pairs = list;
            mode = mine ? mine.current : "";
            counterpart = mine ? (mine.current === "dark" ? mine.light : mine.dark) : "";
            error = "";
        } catch (parseError) {
            error = "Could not read `" + command + " mode pairs --json`: " + parseError;
            warn(error);
        }
    }

    function loadState(contents) {
        const text = String(contents || "").trim();
        if (text.length === 0)
            return;
        try {
            const state = JSON.parse(text);
            const status = String(state.status || "");
            planting = status === "running";
            // A request ends when a run that started after it is over.
            const updated = Date.parse(String(state.updated_at || ""));
            if (requested.length > 0 && !planting && (status === "done" || status === "error") && updated >= requestedAt) {
                if (status === "error")
                    error = "The plant after the switch failed. See: journalctl --user -u 'qreep-mode-*'";
                requested = "";
                requestTimer.stop();
                pulseRequested();
            }
        } catch (parseError) {
            // Half-written state; the next write fixes it.
        }
    }

    function toggle() {
        if (!known)
            return "The saved profile is not part of a light/dark pair. Pick one: spore mode pairs";
        return switchTo(mode === "dark" ? "light" : "dark");
    }

    function switchTo(target) {
        if (busy)
            return "Busy: the desktop is still being planted.";
        if (target === mode)
            return "Already " + target + ".";
        if (!counterpart)
            return "No counterpart for " + profile + ". Add \"counterpart\" to its profile file.";
        return launch([target], target);
    }

    // Keeps the current mode, moves to another pair.
    function usePair(pair) {
        if (busy)
            return "Busy: the desktop is still being planted.";
        const name = mode === "light" ? pair.light : pair.dark;
        if (name === profile)
            return "Already using " + name + ".";
        return launch(["use", name], name);
    }

    function launch(args, label) {
        error = "";
        requested = label;
        requestedAt = Date.now();
        requestTimer.restart();
        Quickshell.execDetached(["systemd-run", "--user", "--collect", "--quiet", "--unit=qreep-mode-" + Date.now(), command, "mode"].concat(args));
        pulseRequested();
        return "Switching: " + label + " (about a minute).";
    }

    // "desktop-nord-tweak-dark-ripening" + "desktop-graphite-light-ripening" -> "ripening"
    function pairLabel(dark, light) {
        const a = String(dark).split("-");
        const b = String(light).split("-");
        const shared = [];
        while (a.length && b.length && a[a.length - 1] === b[b.length - 1]) {
            shared.unshift(a.pop());
            b.pop();
        }
        return shared.length > 0 ? shared.join("-") : String(dark);
    }

    // ... -> "nord-tweak-dark · graphite-light"
    function pairDetail(dark, light) {
        const label = pairLabel(dark, light);
        const strip = name => String(name).replace(/^desktop-/, "").replace(new RegExp("-" + label + "$"), "");
        return strip(dark) + " · " + strip(light);
    }

    function warn(text) {
        (log || fallbackLog).warn(String(text));
    }
}
