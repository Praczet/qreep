import QtQuick

// Pick one of a few short options. `options` is a list of strings.
Rectangle {
    id: rootQySegmented

    required property QtObject tokens
    property var options: []
    property string current: ""

    signal picked(string option)

    implicitWidth: row.implicitWidth + 6
    implicitHeight: tokens.buttonHeight
    radius: tokens.controlRadius
    color: tokens.controlColor
    border.width: 1
    border.color: tokens.borderColor

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: rootQySegmented.options

            Rectangle {
                id: segment

                required property string modelData
                readonly property bool active: modelData === rootQySegmented.current

                width: segmentLabel.implicitWidth + rootQySegmented.tokens.buttonPadding * 2
                height: rootQySegmented.height - 6
                radius: rootQySegmented.tokens.controlRadius - 2
                color: active ? rootQySegmented.tokens.accentColor : (segmentMouse.containsMouse ? rootQySegmented.tokens.hoverColor : "transparent")

                Text {
                    id: segmentLabel

                    anchors.centerIn: parent
                    text: segment.modelData
                    color: segment.active ? rootQySegmented.tokens.onAccentColor : rootQySegmented.tokens.primaryTextColor
                    font.pixelSize: rootQySegmented.tokens.bodyPixelSize
                }

                MouseArea {
                    id: segmentMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootQySegmented.picked(segment.modelData)
                }
            }
        }
    }
}
