import QtQuick
import Quickshell.Io

QtObject {
    id: rootBarPillStateService

    required property QtObject config
    property var knownPills: []
    // Saved in settings.json, so they survive restarts and bar rebuilds. Hand edits apply live.
    readonly property var hiddenPills: listToMap(config.list("bar.hiddenPills"))
    readonly property var pinnedPills: listToMap(config.list("bar.pinnedPills"))

    signal pillStateChanged(string id)

    onHiddenPillsChanged: announceAll()
    onPinnedPillsChanged: announceAll()

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-bar-pill"

        function togglePill(id: string): string {
            return rootBarPillStateService.toggle(id);
        }

        function enablePill(id: string): string {
            return rootBarPillStateService.show(id);
        }

        function disablePill(id: string): string {
            return rootBarPillStateService.hide(id);
        }

        function togglePinned(id: string): string {
            return rootBarPillStateService.togglePinned(id);
        }

        function expandPill(id: string): string {
            return rootBarPillStateService.pin(id);
        }

        function collapsePill(id: string): string {
            return rootBarPillStateService.unpin(id);
        }

        function state(id: string): string {
            return rootBarPillStateService.state(id);
        }

        function listPills(): string {
            return rootBarPillStateService.listPills();
        }
    }

    function isVisible(id) {
        const normalized = normalizeId(id);
        return isKnownPill(normalized) && !hiddenPills[normalized];
    }

    function isPinned(id) {
        const normalized = normalizeId(id);
        return isKnownPill(normalized) && !!pinnedPills[normalized];
    }

    function show(id) {
        const normalized = normalizeId(id);

        if (normalized.length === 0)
            return "";

        if (!isKnownPill(normalized))
            return unknownPillMessage(normalized);

        setFlag("hidden", normalized, false);
        return state(normalized);
    }

    function hide(id) {
        const normalized = normalizeId(id);

        if (normalized.length === 0)
            return "";

        if (!isKnownPill(normalized))
            return unknownPillMessage(normalized);

        setFlag("hidden", normalized, true);
        return state(normalized);
    }

    function toggle(id) {
        const normalized = normalizeId(id);

        if (normalized.length === 0)
            return "";

        if (!isKnownPill(normalized))
            return unknownPillMessage(normalized);

        setFlag("hidden", normalized, !hiddenPills[normalized]);
        return state(normalized);
    }

    function pin(id) {
        const normalized = normalizeId(id);

        if (normalized.length === 0)
            return "";

        if (!isKnownPill(normalized))
            return unknownPillMessage(normalized);

        setFlag("pinned", normalized, true);
        return state(normalized);
    }

    function unpin(id) {
        const normalized = normalizeId(id);

        if (normalized.length === 0)
            return "";

        if (!isKnownPill(normalized))
            return unknownPillMessage(normalized);

        setFlag("pinned", normalized, false);
        return state(normalized);
    }

    function togglePinned(id) {
        const normalized = normalizeId(id);

        if (normalized.length === 0)
            return "";

        if (!isKnownPill(normalized))
            return unknownPillMessage(normalized);

        setFlag("pinned", normalized, !pinnedPills[normalized]);
        return state(normalized);
    }

    function state(id) {
        const normalized = normalizeId(id);

        if (normalized.length === 0)
            return "";

        if (!isKnownPill(normalized))
            return unknownPillMessage(normalized);

        return normalized + " visible=" + isVisible(normalized) + " pinned=" + isPinned(normalized);
    }

    function listPills() {
        const rows = [];

        for (let index = 0; index < knownPills.length; index++) {
            const id = normalizeId(knownPills[index]);

            if (id.length > 0)
                rows.push(state(id));
        }

        return rows.join("\n");
    }

    function setFlag(kind, id, enabled) {
        const key = kind === "hidden" ? "bar.hiddenPills" : "bar.pinnedPills";
        const updated = copyMap(kind === "hidden" ? hiddenPills : pinnedPills);

        if (enabled)
            updated[id] = true;
        else
            delete updated[id];

        const ids = Object.keys(updated).sort();

        if (ids.length > 0)
            config.set(key, ids);
        else
            config.unset(key);
    }

    function listToMap(ids) {
        const map = {};

        for (let index = 0; index < ids.length; index++)
            map[normalizeId(ids[index])] = true;

        return map;
    }

    function announceAll() {
        for (let index = 0; index < knownPills.length; index++)
            pillStateChanged(normalizeId(knownPills[index]));
    }

    function copyMap(source) {
        const updated = {};

        for (const key in source)
            updated[key] = source[key];

        return updated;
    }

    function normalizeId(id) {
        return String(id || "").trim().toLowerCase();
    }

    function isKnownPill(id) {
        const normalized = normalizeId(id);

        for (let index = 0; index < knownPills.length; index++) {
            if (normalizeId(knownPills[index]) === normalized)
                return true;
        }

        return false;
    }

    function knownPillList() {
        const ids = [];

        for (let index = 0; index < knownPills.length; index++) {
            const id = normalizeId(knownPills[index]);

            if (id.length > 0)
                ids.push(id);
        }

        return ids.join(", ");
    }

    function unknownPillMessage(id) {
        return "unknown pill: " + id + " (known: " + knownPillList() + ")";
    }
}
