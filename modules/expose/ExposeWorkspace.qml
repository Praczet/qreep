import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// A workspace as a small copy of its screen: the wallpaper, and every window in its place.
Item {
    id: rootExposeWorkspace

    required property QtObject theme
    required property QtObject service
    required property QtObject map
    required property var workspace
    property string wallpaperSource: ""
    // 0 while the tile fills the screen, 1 in its place on the map. Chrome fades with it.
    property real chrome: 1

    readonly property QtObject et: theme.modules.expose
    readonly property real mapScale: width / workspace.screen.width

    signal windowHovered(var client)
    signal windowActivated(var client)
    signal workspaceActivated

    function windowItems() {
        const items = [];

        for (let index = 0; index < windows.count; index++) {
            const item = windows.itemAt(index);

            if (item)
                items.push(item);
        }
        return items;
    }

    RectangularShadow {
        anchors.fill: parent
        radius: background.radius
        blur: 40
        offset.y: 12
        color: rootExposeWorkspace.et.shadowColor
        opacity: rootExposeWorkspace.chrome
    }

    ClippingRectangle {
        id: background

        anchors.fill: parent
        radius: rootExposeWorkspace.et.tileRadius * rootExposeWorkspace.chrome
        color: rootExposeWorkspace.et.windowColor

        Image {
            anchors.fill: parent
            source: rootExposeWorkspace.wallpaperSource
            // The same for every tile, so they share one decoded picture.
            sourceSize.width: 2560
            fillMode: Image.PreserveAspectCrop
        }

        MouseArea {
            anchors.fill: parent
            onClicked: rootExposeWorkspace.workspaceActivated()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: background.radius
        color: "transparent"
        border.width: rootExposeWorkspace.workspace.current ? 2 : 1
        border.color: rootExposeWorkspace.workspace.current ? Qt.alpha(rootExposeWorkspace.et.accentColor, 0.75) : rootExposeWorkspace.et.glassBorderColor
        opacity: rootExposeWorkspace.chrome
    }

    Repeater {
        id: windows

        model: rootExposeWorkspace.workspace.clients

        ExposeWindow {
            required property var modelData

            readonly property var spot: rootExposeWorkspace.map.place(modelData, rootExposeWorkspace.workspace.screen, rootExposeWorkspace.mapScale)

            theme: rootExposeWorkspace.theme
            client: modelData
            iconSource: rootExposeWorkspace.service.iconSource(modelData)
            mapScale: rootExposeWorkspace.mapScale
            x: spot.x
            y: spot.y
            width: spot.width
            height: spot.height
            outside: spot.outside
            selected: rootExposeWorkspace.chrome > 0.5 && modelData.address === rootExposeWorkspace.service.selectedAddress
            matched: rootExposeWorkspace.service.matches(modelData, rootExposeWorkspace.service.searchQuery)

            onHovered: rootExposeWorkspace.windowHovered(modelData)
            onActivated: rootExposeWorkspace.windowActivated(modelData)
        }
    }

    // Filled where you are, outlined where the chosen window is.
    Rectangle {
        id: label

        readonly property bool current: rootExposeWorkspace.workspace.current
        readonly property bool holdsSelection: rootExposeWorkspace.workspace.clients.some(client => client.address === rootExposeWorkspace.service.selectedAddress)

        anchors {
            left: parent.left
            bottom: parent.top
            bottomMargin: 10
        }
        width: Math.max(height, labelRow.implicitWidth + 32)
        height: labelRow.implicitHeight + 12
        radius: height / 2
        color: current ? rootExposeWorkspace.et.accentColor : rootExposeWorkspace.et.glassColor
        border.width: holdsSelection ? 2 : 1
        border.color: holdsSelection ? rootExposeWorkspace.et.accentColor : rootExposeWorkspace.et.glassBorderColor
        opacity: rootExposeWorkspace.chrome

        Row {
            id: labelRow

            anchors.centerIn: parent
            spacing: 12

            Text {
                id: title

                text: rootExposeWorkspace.workspace.title
                textFormat: Text.PlainText
                color: label.current ? rootExposeWorkspace.et.onAccentColor : rootExposeWorkspace.et.textColor
                font.pixelSize: rootExposeWorkspace.et.labelPixelSize
                font.weight: Font.Bold
            }

            Text {
                anchors.baseline: title.baseline
                visible: text.length > 0
                text: label.current ? "you are here" : rootExposeWorkspace.workspace.hint
                color: label.current ? rootExposeWorkspace.et.onAccentColor : rootExposeWorkspace.et.dimTextColor
                font.pixelSize: rootExposeWorkspace.et.labelHintPixelSize
            }
        }
    }
}
