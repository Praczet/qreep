import QtQuick

// A workspace's hover card: its windows drawn where they are on the monitor, to scale,
// each with its app's icon, the one you would land on lit; then the windows as a list,
// most recently used first. Only geometry Hyprland reports: no picture of any window.
// No Quickshell imports (icons come in through iconSource), so it renders offscreen.
Column {
    id: rootWorkspaceTooltip

    required property QtObject wt
    // A WorkspaceService.workspaceItem, or null while nothing is hovered.
    property var workspace: null
    // client -> icon url
    property var iconSource: client => ""
    // client -> "firefox"
    property var appLabel: client => String(client.class || "")

    readonly property var clients: workspace && Array.isArray(workspace.clients) ? workspace.clients.filter(client => !client.hidden) : []
    // Most recently used first: Hyprland counts focusHistoryID up from 0, the latest.
    readonly property var recent: clients.slice().sort((left, right) => Number(left.focusHistoryID) - Number(right.focusHistoryID))
    readonly property string lastUsed: recent.length > 0 ? String(recent[0].address) : ""
    readonly property var box: frame()
    readonly property real mapScale: box.width > 0 ? map.width / box.width : 1

    spacing: 12
    width: wt.cardWidth

    // --- name -------------------------------------------------------------------------
    Item {
        width: parent.width
        height: name.implicitHeight

        Text {
            id: name

            text: rootWorkspaceTooltip.workspace ? (rootWorkspaceTooltip.workspace.isSpecial ? "Special: " : rootWorkspaceTooltip.workspace.isNamed ? "" : "Workspace ") + rootWorkspaceTooltip.workspace.displayName : ""
            textFormat: Text.PlainText
            color: rootWorkspaceTooltip.wt.cardTextColor
            font.pixelSize: rootWorkspaceTooltip.wt.cardNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            anchors.right: parent.right
            anchors.baseline: name.baseline
            text: (rootWorkspaceTooltip.workspace && rootWorkspaceTooltip.workspace.active ? "here  ·  " : "") + rootWorkspaceTooltip.countText()
            color: rootWorkspaceTooltip.workspace && rootWorkspaceTooltip.workspace.active ? rootWorkspaceTooltip.wt.cardAccentColor : rootWorkspaceTooltip.wt.cardDimColor
            font.pixelSize: rootWorkspaceTooltip.wt.cardBodyPixelSize
        }
    }

    // --- the map -------------------------------------------------------------------------
    Rectangle {
        id: map

        visible: rootWorkspaceTooltip.clients.length > 0
        width: parent.width
        height: Math.max(rootWorkspaceTooltip.wt.cardMapMinHeight, Math.min(rootWorkspaceTooltip.wt.cardMapMaxHeight, rootWorkspaceTooltip.box.width > 0 ? width * rootWorkspaceTooltip.box.height / rootWorkspaceTooltip.box.width : 0))
        radius: 8
        color: rootWorkspaceTooltip.wt.cardScreenColor
        border.width: 1
        border.color: rootWorkspaceTooltip.wt.cardFaintColor
        clip: true

        Repeater {
            // Tiled first, floating on top, as Hyprland stacks them.
            model: rootWorkspaceTooltip.clients.slice().sort((left, right) => (left.floating ? 1 : 0) - (right.floating ? 1 : 0))

            Rectangle {
                id: window

                required property var modelData

                readonly property bool last: String(modelData.address) === rootWorkspaceTooltip.lastUsed
                readonly property bool full: Number(modelData.fullscreen || 0) > 0
                readonly property real side: Math.min(width, height)

                x: full ? 0 : (Number(modelData.at[0]) - rootWorkspaceTooltip.box.x) * rootWorkspaceTooltip.mapScale
                y: full ? 0 : (Number(modelData.at[1]) - rootWorkspaceTooltip.box.y) * (map.height / Math.max(1, rootWorkspaceTooltip.box.height))
                width: full ? map.width : Math.max(4, Number(modelData.size[0]) * rootWorkspaceTooltip.mapScale)
                height: full ? map.height : Math.max(4, Number(modelData.size[1]) * (map.height / Math.max(1, rootWorkspaceTooltip.box.height)))
                radius: 4
                color: last ? Qt.alpha(rootWorkspaceTooltip.wt.cardAccentColor, 0.22) : rootWorkspaceTooltip.wt.cardWindowColor
                border.width: last ? 1.5 : 1
                border.color: last ? rootWorkspaceTooltip.wt.cardAccentColor : modelData.floating ? rootWorkspaceTooltip.wt.cardDimColor : rootWorkspaceTooltip.wt.cardFaintColor

                Image {
                    anchors.centerIn: parent
                    visible: window.side >= 14
                    width: Math.min(rootWorkspaceTooltip.wt.cardMapIconSize, window.side - 6)
                    height: width
                    sourceSize.width: 64
                    sourceSize.height: 64
                    source: rootWorkspaceTooltip.iconSource(window.modelData)
                    opacity: window.last ? 1 : 0.8
                }
            }
        }
    }

    // --- the list ------------------------------------------------------------------------
    Column {
        visible: rootWorkspaceTooltip.recent.length > 0
        width: parent.width
        spacing: 4

        Repeater {
            model: rootWorkspaceTooltip.recent.slice(0, rootWorkspaceTooltip.wt.cardListShown)

            Item {
                id: row

                required property var modelData

                readonly property bool last: String(modelData.address) === rootWorkspaceTooltip.lastUsed

                width: rootWorkspaceTooltip.width
                height: 20

                Image {
                    id: rowIcon

                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    sourceSize.width: 32
                    sourceSize.height: 32
                    source: rootWorkspaceTooltip.iconSource(row.modelData)
                }

                Text {
                    id: rowApp

                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: rowIcon.right
                    anchors.leftMargin: 9
                    text: rootWorkspaceTooltip.nameText(row.modelData)
                    textFormat: Text.PlainText
                    color: row.last ? rootWorkspaceTooltip.wt.cardTextColor : rootWorkspaceTooltip.wt.cardDimColor
                    font.pixelSize: rootWorkspaceTooltip.wt.cardBodyPixelSize
                    font.weight: row.last ? Font.DemiBold : Font.Normal
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: rowApp.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    text: rootWorkspaceTooltip.isWebApp(row.modelData) ? "web app" : rootWorkspaceTooltip.titleText(row.modelData)
                    textFormat: Text.PlainText
                    color: rootWorkspaceTooltip.wt.cardFaintColor
                    font.pixelSize: rootWorkspaceTooltip.wt.cardSmallPixelSize + 1
                    elide: Text.ElideRight
                }
            }
        }

        Text {
            visible: rootWorkspaceTooltip.recent.length > rootWorkspaceTooltip.wt.cardListShown
            text: "and " + (rootWorkspaceTooltip.recent.length - rootWorkspaceTooltip.wt.cardListShown) + " more"
            color: rootWorkspaceTooltip.wt.cardFaintColor
            font.pixelSize: rootWorkspaceTooltip.wt.cardSmallPixelSize + 1
        }
    }

    Text {
        visible: rootWorkspaceTooltip.clients.length === 0
        text: "Nothing open here."
        color: rootWorkspaceTooltip.wt.cardDimColor
        font.pixelSize: rootWorkspaceTooltip.wt.cardBodyPixelSize
    }

    Text {
        text: rootWorkspaceTooltip.workspace && rootWorkspaceTooltip.workspace.active ? "Right-click: pick a window  ·  Scroll: next, previous" : "Click: go there  ·  Right-click: pick a window"
        color: rootWorkspaceTooltip.wt.cardFaintColor
        font.pixelSize: rootWorkspaceTooltip.wt.cardSmallPixelSize
    }

    // The monitor the workspace lives on; without one, the box around its windows.
    function frame() {
        const monitor = workspace ? workspace.monitorBox : null;

        if (monitor && monitor.width > 0 && monitor.height > 0)
            return monitor;
        if (clients.length === 0)
            return { "x": 0, "y": 0, "width": 0, "height": 0 };

        let left = Infinity, top = Infinity, right = -Infinity, bottom = -Infinity;

        for (const client of clients) {
            left = Math.min(left, Number(client.at[0]));
            top = Math.min(top, Number(client.at[1]));
            right = Math.max(right, Number(client.at[0]) + Number(client.size[0]));
            bottom = Math.max(bottom, Number(client.at[1]) + Number(client.size[1]));
        }
        return { "x": left, "y": top, "width": right - left, "height": bottom - top };
    }

    function countText() {
        const count = workspace ? workspace.windowCount : 0;

        return count === 0 ? "empty" : count + (count === 1 ? " window" : " windows");
    }

    // A Chrome web app's class names only the Chrome profile ("Default"); its title
    // is the app's real name.
    function isWebApp(client) {
        return /^chrome-/.test(String(client.class || "")) && /^(Default|Profile \d+)$/.test(appLabel(client));
    }

    function nameText(client) {
        if (isWebApp(client))
            return String(client.title || "").replace(/\s*\(PWA\)$/, "").trim() || "web app";
        return appLabel(client);
    }

    // The title without the app's name trailing it ("… — Mozilla Firefox").
    function titleText(client) {
        const title = String(client.title || "").trim();
        const app = appLabel(client);

        return title.replace(new RegExp("\\s+[-—–]\\s+[^-—–]*" + app.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "[^-—–]*$", "i"), "");
    }
}
