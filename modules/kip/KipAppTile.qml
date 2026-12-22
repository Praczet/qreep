import QtQuick
import QtQuick.Effects

// One app in KIP's launcher. spot is its place from KipAppView's layout pass, or null
// when it is not shown: then it shrinks away where it stood. Selected, its icon grows
// and its neighbours on the row step aside; in Your usual its size says how much you
// use it and a glow says you used it lately.
Item {
    id: rootKipAppTile

    required property QtObject view

    required property var entry
    property var spot: null
    property bool usual: false

    readonly property bool shown: spot !== null
    readonly property int flatIndex: shown ? spot.index : -1
    readonly property bool selected: shown && flatIndex === view.selectedIndex
    readonly property var selectedSpot: view.count > 0 ? view.layout.tiles[Math.min(view.selectedIndex, view.count - 1)] : null
    // The neighbours on the selected row step aside a little.
    readonly property real nudge: {
        if (!shown || !selectedSpot || selected || spot.row !== selectedSpot.row)
            return 0;
        const apart = spot.col - selectedSpot.col;
        const push = Math.abs(apart) === 1 ? view.kipTheme.appNudge : Math.abs(apart) === 2 ? view.kipTheme.appNudge / 3 : 0;
        return Math.sign(apart) * push;
    }
    readonly property real weight: usual ? view.apps.weightOf(entry) : 0
    readonly property real recency: usual ? view.apps.recencyOf(entry) : 0
    readonly property real iconSize: view.gridMode ? view.kipTheme.appGridIconSize * (usual ? 0.8 + 0.3 * Math.sqrt(weight) : 1) : view.kipTheme.appListIconSize
    // Where it stood last, so a tile that stops matching shrinks there.
    property real homeX: 0
    property real homeY: 0
    property bool placed: false

    function goHome() {
        // spot itself, not shown: this runs before shown has caught up.
        if (!spot)
            return;
        homeX = spot.x;
        homeY = spot.y;
        if (!placed)
            Qt.callLater(() => rootKipAppTile.placed = true);
    }

    Component.onCompleted: goHome()
    onSpotChanged: goHome()

    x: homeX + 3 + nudge
    y: homeY + 3
    z: selected ? 2 : 1
    width: view.cellWidth - 6
    height: view.cellHeight - 6
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.5
    visible: opacity > 0.01

    Behavior on x {
        enabled: rootKipAppTile.placed

        NumberAnimation {
            duration: view.kipTheme.appMoveDuration
            easing.type: Easing.OutCubic
        }
    }

    Behavior on y {
        enabled: rootKipAppTile.placed

        NumberAnimation {
            duration: view.kipTheme.appMoveDuration
            easing.type: Easing.OutCubic
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: view.kipTheme.appFadeDuration
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: view.kipTheme.appFadeDuration
            easing.type: Easing.OutCubic
        }
    }

    // Used lately: a soft glow behind the icon.
    RectangularShadow {
        visible: rootKipAppTile.recency > 0 && view.gridMode
        anchors.centerIn: tileIcon
        width: rootKipAppTile.iconSize * 0.9
        height: width
        radius: width / 2
        blur: rootKipAppTile.iconSize * 0.7
        spread: 0
        color: view.kipTheme.appRecentGlowColor
        opacity: rootKipAppTile.recency
    }

    Image {
        id: tileIcon

        x: view.gridMode ? (parent.width - width) / 2 : 10
        y: view.gridMode ? 10 + (view.kipTheme.appGridIconSize - height) / 2 : (parent.height - height) / 2
        width: rootKipAppTile.iconSize
        height: width
        source: view.apps.iconSource(rootKipAppTile.entry)
        sourceSize.width: view.kipTheme.appGridIconSize * 2.5
        sourceSize.height: view.kipTheme.appGridIconSize * 2.5
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
        scale: rootKipAppTile.selected ? view.kipTheme.appSelectedIconScale : 1

        Behavior on scale {
            NumberAnimation {
                duration: view.kipTheme.appMoveDuration
                easing.type: Easing.OutBack
                easing.overshoot: 2
            }
        }
    }

    Text {
        visible: view.gridMode
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            topMargin: 16 + view.kipTheme.appGridIconSize
            leftMargin: 6
            rightMargin: 6
        }
        text: rootKipAppTile.entry.name
        color: view.kipTheme.primaryTextColor
        font.pixelSize: view.kipTheme.bodyPixelSize - 1
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }

    Column {
        visible: !view.gridMode
        anchors {
            left: tileIcon.right
            leftMargin: 10
            right: parent.right
            rightMargin: 34
            verticalCenter: parent.verticalCenter
        }

        Text {
            width: parent.width
            text: rootKipAppTile.entry.name
            color: view.kipTheme.primaryTextColor
            font.pixelSize: view.kipTheme.bodyPixelSize
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: text.length > 0
            text: rootKipAppTile.entry.genericName || rootKipAppTile.entry.comment || ""
            color: view.kipTheme.secondaryTextColor
            font.pixelSize: view.kipTheme.metaPixelSize
            elide: Text.ElideRight
        }
    }

    // What Enter does, on the tile it will do it to.
    Rectangle {
        anchors.top: view.gridMode ? parent.top : undefined
        anchors.verticalCenter: view.gridMode ? undefined : parent.verticalCenter
        anchors.right: parent.right
        anchors.margins: 7
        width: 22
        height: 18
        radius: 6
        color: view.kipTheme.commandHighlightColor
        opacity: rootKipAppTile.selected ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: view.kipTheme.appFadeDuration
            }
        }

        Text {
            anchors.centerIn: parent
            text: "↵"
            color: view.kipTheme.primaryTextColor
            font.pixelSize: view.kipTheme.metaPixelSize
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: rootKipAppTile.shown
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: view.activated(rootKipAppTile.flatIndex)
    }
}
