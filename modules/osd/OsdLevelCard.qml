import QtQuick

// Volume, microphone and brightness: a sign, a slim bar, and the number. No Quickshell in
// here, so tests/tst_osd_level.qml can load it.
Item {
    id: rootOsdLevelCard

    required property QtObject theme
    // { kind: "volume" | "mic" | "brightness", value: percent, muted, problem }
    required property var level
    readonly property QtObject st: theme.modules.osd
    readonly property bool off: level.muted === true
    readonly property string problem: level.problem || ""
    // Sound can go over 100 %; the bar cannot.
    readonly property real filled: Math.max(0, Math.min(1, (level.value || 0) / 100))
    readonly property string sign: {
        const value = level.value || 0;

        if (level.kind === "mic")
            return off ? "\u{F036D}" : "\u{F036C}";
        if (level.kind === "brightness")
            return value >= 67 ? "\u{F00E0}" : value >= 34 ? "\u{F00DF}" : "\u{F00DE}";
        if (off || value <= 0)
            return "\u{F0581}";
        return value >= 67 ? "\u{F057E}" : value >= 34 ? "\u{F0580}" : "\u{F057F}";
    }

    implicitWidth: st.levelWidth
    implicitHeight: st.levelSignSize + st.playerPadding * 2

    Rectangle {
        id: tile

        x: rootOsdLevelCard.st.playerPadding
        anchors.verticalCenter: parent.verticalCenter
        width: rootOsdLevelCard.st.levelSignSize
        height: width
        radius: rootOsdLevelCard.st.playerCoverRadius
        color: rootOsdLevelCard.st.playerSoftColor

        Text {
            anchors.centerIn: parent
            text: rootOsdLevelCard.sign
            color: rootOsdLevelCard.off || rootOsdLevelCard.problem ? rootOsdLevelCard.st.secondaryTextColor : rootOsdLevelCard.st.accentColor
            font.family: rootOsdLevelCard.theme.iconFontFamily
            font.pixelSize: rootOsdLevelCard.st.levelSignPixelSize
        }
    }

    Rectangle {
        id: track

        anchors.left: tile.right
        anchors.leftMargin: rootOsdLevelCard.st.playerSpacing
        anchors.right: number.left
        anchors.rightMargin: rootOsdLevelCard.st.playerSpacing - 4
        anchors.verticalCenter: parent.verticalCenter
        visible: rootOsdLevelCard.problem === ""
        height: rootOsdLevelCard.st.levelBarHeight
        radius: height / 2
        color: rootOsdLevelCard.st.playerRimColor

        Rectangle {
            objectName: "fill"
            width: rootOsdLevelCard.filled > 0 ? Math.max(height, parent.width * rootOsdLevelCard.filled) : 0
            height: parent.height
            radius: parent.radius
            color: rootOsdLevelCard.off ? rootOsdLevelCard.st.secondaryTextColor : rootOsdLevelCard.st.accentColor
            opacity: rootOsdLevelCard.off ? 0.45 : 1

            Behavior on width {
                NumberAnimation {
                    duration: rootOsdLevelCard.st.levelMoveDuration
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Text {
        id: number

        anchors.right: parent.right
        anchors.rightMargin: rootOsdLevelCard.st.playerPadding + 4
        anchors.verticalCenter: parent.verticalCenter
        // Room for "100%", so the bar keeps its length.
        width: 48
        visible: rootOsdLevelCard.problem === ""
        horizontalAlignment: Text.AlignRight
        text: rootOsdLevelCard.off ? "off" : Math.round(rootOsdLevelCard.level.value || 0) + "%"
        color: rootOsdLevelCard.st.secondaryTextColor
        font.pixelSize: rootOsdLevelCard.st.titleTextPixelSize
    }

    Text {
        anchors.left: tile.right
        anchors.leftMargin: rootOsdLevelCard.st.playerSpacing
        anchors.right: parent.right
        anchors.rightMargin: rootOsdLevelCard.st.playerPadding
        anchors.verticalCenter: parent.verticalCenter
        visible: rootOsdLevelCard.problem !== ""
        text: rootOsdLevelCard.problem
        color: rootOsdLevelCard.st.primaryTextColor
        font.pixelSize: rootOsdLevelCard.st.titleTextPixelSize
        elide: Text.ElideRight
    }
}
