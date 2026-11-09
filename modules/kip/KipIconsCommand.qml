import QtQuick

// /icon as the panel sees it: live search, the selection, the actions menu.
// KipIconService does the searching. host is KipPanel.
Item {
    id: rootKipIconsCommand

    required property QtObject host
    required property QtObject icons

    readonly property QtObject kt: host.kt
    readonly property bool active: host.contentState === "icons"
    property int index: 0
    readonly property bool listVisible: active && icons.icons.length > 0
    readonly property int columns: kt.iconColumns
    readonly property string eventKey: icons.eventKey

    Connections {
        target: rootKipIconsCommand.icons

        function onResultsReplaced() {
            rootKipIconsCommand.index = 0;
        }
    }

    Timer {
        id: searchTimer

        interval: rootKipIconsCommand.kt.iconSearchDelay
        repeat: false
        onTriggered: {
            if (rootKipIconsCommand.wanted())
                rootKipIconsCommand.icons.search(rootKipIconsCommand.host.parsed.argument);
        }
    }

    function reset() {
        searchTimer.stop();
        index = 0;
        icons.reset();
    }

    // One letter would match most of a million files and tell you nothing.
    function wanted() {
        const parsed = host.parsed;

        return parsed.mode === "ready" && parsed.command !== null && parsed.command.kind === "icons" && parsed.argument.trim().length >= kt.iconMinimumQuery;
    }

    function schedule() {
        host.chooserHit = null;
        host.contentState = "icons";
        searchTimer.restart();
    }

    function load(argument) {
        if (String(argument || "").trim().length < kt.iconMinimumQuery) {
            host.notice = "/icon needs at least " + kt.iconMinimumQuery + " letters.";
            return;
        }

        host.contentState = "icons";
        searchTimer.stop();
        icons.search(argument);
    }

    function fileUrl(icon) {
        return "file://" + icon.path.split("/").map(encodeURIComponent).join("/");
    }

    function activate() {
        const icon = icons.icons[index];

        if (icon)
            host.openChooser({ absolutePath: icon.path, iconName: icon.name }, icon.name, kt.iconActions, fileUrl(icon));
    }

    function submit() {
        if (icons.status === "error")
            load(host.parsed.argument);
        else if (listVisible)
            activate();
    }

    function handleKey(event) {
        if (!listVisible)
            return false;

        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            index = host.clampIndex(index + (event.key === Qt.Key_Right ? 1 : -1), icons.icons.length);
            event.accepted = true;
            return true;
        }

        if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            index = host.clampIndex(index + (event.key === Qt.Key_Down ? 1 : -1) * columns, icons.icons.length);
            event.accepted = true;
            return true;
        }

        return false;
    }

    function status() {
        switch (icons.status) {
        case "loading":
            return icons.icons.length > 0 ? "searching" : "searching (the first search builds the index, a few seconds)";
        case "done":
            return (icons.total > icons.icons.length ? "first " + icons.icons.length + " of " + icons.total : icons.total) + " icons · " + icons.currentTheme + " first";
        case "empty":
            return "no icon name contains “" + icons.query + "”";
        case "error":
            return icons.errorText;
        }
        return "";
    }

    function enterLabel() {
        return icons.status === "error" ? "retry" : (listVisible ? "actions" : "");
    }

    function keyHints() {
        if (icons.status === "error")
            return "Enter retry · Esc back";
        return listVisible ? "←→↑↓ move · Enter actions · Esc back" : "Esc back";
    }
}
