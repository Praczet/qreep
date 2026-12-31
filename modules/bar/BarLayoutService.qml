import QtQuick
import Quickshell.Io

// Which slot each bar item sits in, and in what order. Saved in settings.json as
// bar.slots; Bar.qml does the actual moving. This only ever arranges items:
// hiding one is BarPillStateService's job, and leaving an item out of a slot
// list does not hide it. It goes back to the end of its default slot, so a typo
// can't lose the launcher and a new pill can't go missing from an old file.
QtObject {
    id: rootBarLayoutService

    required property QtObject config
    readonly property var slotNames: ["left", "center", "right"]
    readonly property var defaultSlots: ({
            left: ["launcher", "city", "workspaces"],
            center: ["potato-fast", "timer", "record", "awake", "dnd", "doctor", "resume", "clock", "mpris"],
            right: ["questlog", "upchecker", "monitorprofile", "nightlight", "thememode", "borg", "vitals", "battery", "network", "language", "wayvibes", "volume", "tray", "power"]
        })
    readonly property var slots: resolveSlots(config.get("bar.slots", null))
    // A string, so it only signals when the layout really changed, not on every settings write.
    readonly property string layoutKey: JSON.stringify(slots)

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-bar-layout"

        function listSlots(): string {
            return rootBarLayoutService.listSlots();
        }

        function movePill(id: string, slot: string, position: int): string {
            return rootBarLayoutService.move(id, slot, position);
        }

        function resetLayout(): string {
            return rootBarLayoutService.reset();
        }
    }

    function resolveSlots(saved) {
        const known = allIds();
        const placed = {};
        const resolved = {};

        for (const slot of slotNames) {
            resolved[slot] = [];

            const wanted = saved && Array.isArray(saved[slot]) ? saved[slot] : [];

            for (const value of wanted) {
                const id = String(value).trim().toLowerCase();

                if (known.indexOf(id) >= 0 && !placed[id]) {
                    placed[id] = true;
                    resolved[slot].push(id);
                }
            }
        }

        for (const slot of slotNames) {
            for (const id of defaultSlots[slot]) {
                if (!placed[id])
                    resolved[slot].push(id);
            }
        }

        return resolved;
    }

    // position is 0-based within the slot; past the end means last.
    function move(id, slot, position) {
        const normalized = String(id || "").trim().toLowerCase();
        const target = String(slot || "").trim().toLowerCase();

        if (allIds().indexOf(normalized) < 0)
            return "unknown pill: " + normalized + " (known: " + allIds().join(", ") + ")";

        if (slotNames.indexOf(target) < 0)
            return "unknown slot: " + target + " (known: " + slotNames.join(", ") + ")";

        const updated = {};

        for (const name of slotNames)
            updated[name] = slots[name].filter(item => item !== normalized);

        const index = Math.max(0, Math.min(position, updated[target].length));

        updated[target].splice(index, 0, normalized);
        config.set("bar.slots", updated);
        return listSlots();
    }

    function reset() {
        config.unset("bar.slots");
        return listSlots();
    }

    function allIds() {
        return slotNames.reduce((ids, slot) => ids.concat(defaultSlots[slot]), []);
    }

    function listSlots() {
        return slotNames.map(slot => slot + ": " + slots[slot].join(" ")).join("\n");
    }
}
