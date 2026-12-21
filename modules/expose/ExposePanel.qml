import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// The map of all workspaces. `zoom` runs the show: at 0 the hero workspace covers the
// screen exactly like the real one does, at 1 it sits in its place between the others.
PanelWindow {
    id: rootExposePanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen

    readonly property QtObject et: theme.modules.expose
    readonly property var workspaces: service.workspaces
    readonly property var tiles: geometry.pack(workspaces.map(workspace => workspace.screen.width / workspace.screen.height), stage.width, stage.height, et.gap, et.labelHeight, height * et.maxTileHeight)
    readonly property var selected: service.selectedClient()
    // The workspace the zoom starts from or ends in.
    property string heroName: service.currentWorkspaceName
    property real zoom: 0

    signal closeRequested
    // bring: fetch the window here instead of going there.
    signal activateRequested(var client, bool bring)
    signal workspaceRequested(var workspace)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "qreep-expose"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Behavior on zoom {
        NumberAnimation {
            duration: rootExposePanel.et.zoomDuration
            easing.type: Easing.OutCubic
        }
    }

    Component.onCompleted: enterTimer.start()

    onPanelOpenChanged: {
        if (panelOpen)
            heroName = service.currentWorkspaceName;
        else
            heroName = service.leavingTo.length > 0 ? service.leavingTo : service.currentWorkspaceName;
        zoom = panelOpen ? 1 : 0;
    }

    ExposeMap {
        id: geometry
    }

    // One frame at zoom 0 first, or there is nothing to zoom from.
    Timer {
        id: enterTimer

        interval: 16
        onTriggered: {
            searchInput.forceActiveFocus();
            rootExposePanel.zoom = rootExposePanel.panelOpen ? 1 : 0;
        }
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: rootExposePanel.service.wallpaperSource
        // Tiny on purpose: it is about to be blurred.
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        opacity: rootExposePanel.zoom
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootExposePanel.et.scrimColor
        opacity: rootExposePanel.zoom
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootExposePanel.closeRequested()
    }

    Item {
        id: stage

        anchors {
            fill: parent
            topMargin: rootExposePanel.et.topMargin
            bottomMargin: rootExposePanel.et.bottomMargin
            leftMargin: rootExposePanel.et.sideMargin
            rightMargin: rootExposePanel.et.sideMargin
        }

        Repeater {
            id: repeater

            model: rootExposePanel.workspaces

            ExposeWorkspace {
                id: tile

                required property var modelData
                required property int index

                readonly property var spot: rootExposePanel.tiles[index] || ({ x: 0, y: 0, width: 1, height: 1 })
                readonly property bool hero: modelData.name === rootExposePanel.heroName
                // Everything else steps back a little while the hero covers the screen.
                readonly property real away: hero ? 0 : 1 - rootExposePanel.zoom

                theme: rootExposePanel.theme
                service: rootExposePanel.service
                map: geometry
                workspace: modelData
                wallpaperSource: rootExposePanel.service.wallpaperSource
                chrome: rootExposePanel.zoom
                z: hero ? 1 : 0
                x: hero ? mix(-stage.x, spot.x) : spot.x
                y: hero ? mix(-stage.y, spot.y) : spot.y
                width: hero ? mix(rootExposePanel.width, spot.width) : spot.width
                height: hero ? mix(rootExposePanel.height, spot.height) : spot.height
                opacity: 1 - away
                scale: 1 - away * 0.12

                onWindowHovered: client => rootExposePanel.service.selectAddress(client.address)
                onWindowActivated: client => rootExposePanel.activateRequested(client, false)
                onWorkspaceActivated: rootExposePanel.workspaceRequested(modelData)

                function mix(from, to) {
                    return from + (to - from) * rootExposePanel.zoom;
                }
            }
        }
    }

    Rectangle {
        id: searchBox

        anchors.horizontalCenter: parent.horizontalCenter
        y: 28 - (1 - rootExposePanel.zoom) * 60
        width: rootExposePanel.et.searchWidth
        height: rootExposePanel.et.searchHeight
        radius: height / 2
        color: rootExposePanel.et.glassColor
        border.width: 1
        border.color: searchInput.text.length > 0 ? rootExposePanel.et.accentColor : rootExposePanel.et.glassBorderColor
        opacity: rootExposePanel.zoom

        Text {
            id: searchIcon

            anchors {
                left: parent.left
                leftMargin: 20
                verticalCenter: parent.verticalCenter
            }
            text: "󰍉"
            color: rootExposePanel.et.dimTextColor
            font.family: rootExposePanel.theme.iconFontFamily
            font.pixelSize: rootExposePanel.et.searchPixelSize + 2
        }

        TextInput {
            id: searchInput

            anchors {
                left: searchIcon.right
                leftMargin: 12
                right: found.left
                rightMargin: 12
                verticalCenter: parent.verticalCenter
            }
            clip: true
            color: rootExposePanel.et.textColor
            selectionColor: rootExposePanel.et.accentColor
            selectedTextColor: rootExposePanel.et.onAccentColor
            font.pixelSize: rootExposePanel.et.searchPixelSize
            onTextChanged: rootExposePanel.service.setSearchQuery(text)
            Keys.priority: Keys.BeforeItem
            Keys.onPressed: event => rootExposePanel.handleKey(event)

            Text {
                visible: searchInput.text.length === 0
                text: "Type to find a window"
                color: rootExposePanel.et.dimTextColor
                font: searchInput.font
            }
        }

        Text {
            id: found

            anchors {
                right: parent.right
                rightMargin: 20
                verticalCenter: parent.verticalCenter
            }
            text: searchInput.text.length === 0 ? "" : rootExposePanel.service.matchCount === 0 ? "nothing found" : rootExposePanel.service.matchCount + " found"
            color: rootExposePanel.et.dimTextColor
            font.pixelSize: rootExposePanel.et.captionPixelSize
        }
    }

    Rectangle {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 26 - (1 - rootExposePanel.zoom) * 80
        }
        visible: rootExposePanel.selected !== null
        width: Math.min(caption.implicitWidth + 44, rootExposePanel.width - rootExposePanel.et.sideMargin * 2)
        height: caption.implicitHeight + 24
        radius: height / 2
        color: rootExposePanel.et.glassColor
        border.width: 1
        border.color: rootExposePanel.et.glassBorderColor
        opacity: rootExposePanel.zoom

        Row {
            id: caption

            anchors.centerIn: parent
            spacing: 16

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: rootExposePanel.et.captionIconSize
                height: width
                sourceSize: Qt.size(96, 96)
                source: rootExposePanel.selected ? rootExposePanel.service.iconSource(rootExposePanel.selected) : ""
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: Math.min(implicitWidth, 900)
                    text: rootExposePanel.selected ? rootExposePanel.selected.title || rootExposePanel.selected.appLabel : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: rootExposePanel.et.textColor
                    font.pixelSize: rootExposePanel.et.captionTitlePixelSize
                    font.weight: Font.DemiBold
                }

                Text {
                    text: rootExposePanel.describe(rootExposePanel.selected)
                    textFormat: Text.PlainText
                    color: rootExposePanel.et.dimTextColor
                    font.pixelSize: rootExposePanel.et.captionPixelSize
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 20
                text: "Enter  go there\nShift+Enter  bring it here"
                color: rootExposePanel.et.dimTextColor
                font.pixelSize: rootExposePanel.et.captionPixelSize
                lineHeight: 1.2
            }
        }
    }

    function describe(client) {
        if (!client)
            return "";

        const workspace = workspaces.find(item => item.name === client.workspaceName);
        const parts = [client.appLabel, workspace && workspace.id <= 0 ? workspace.title : "workspace " + client.workspaceName];

        if (client.tabs > 1)
            parts.push("tab " + (client.tab + 1) + " of " + client.tabs);
        if (workspace && geometry.place(client, workspace.screen, 1).outside)
            parts.push("outside the screen: Shift+Enter brings it back");
        return parts.join("  ·  ");
    }

    function move(direction) {
        const items = [];

        for (let index = 0; index < repeater.count; index++) {
            const tile = repeater.itemAt(index);

            if (tile)
                items.push(...tile.windowItems().filter(item => item.matched));
        }

        const rects = items.map(item => {
            const corner = item.mapToItem(stage, 0, 0);

            return { x: corner.x, y: corner.y, width: item.width, height: item.height };
        });
        const next = geometry.nearest(rects, items.findIndex(item => item.client.address === service.selectedAddress), direction);

        if (next >= 0)
            service.selectAddress(items[next].client.address);
    }

    function handleKey(event) {
        const directions = {
            [Qt.Key_Left]: "left",
            [Qt.Key_Right]: "right",
            [Qt.Key_Up]: "up",
            [Qt.Key_Down]: "down"
        };

        if (directions[event.key]) {
            move(directions[event.key]);
        } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            service.selectNext(event.key === Qt.Key_Tab ? 1 : -1);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (selected)
                activateRequested(selected, (event.modifiers & Qt.ShiftModifier) !== 0);
        } else if (event.key === Qt.Key_Escape) {
            if (searchInput.text.length > 0)
                searchInput.clear();
            else
                closeRequested();
        } else {
            return;
        }
        event.accepted = true;
    }
}
