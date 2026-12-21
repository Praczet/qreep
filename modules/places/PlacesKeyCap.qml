import QtQuick

// A shortcut that shows itself only while its modifier is held. Placed over things, so
// nothing moves when it appears.
Rectangle {
    id: rootPlacesKeyCap

    required property QtObject pt
    property string text: ""
    property bool shown: false

    width: label.implicitWidth + 12
    height: label.implicitHeight + 4
    radius: 5
    color: pt.keyCapColor
    border.width: 1
    border.color: pt.withAlpha(pt.primaryTextColor, 0.3)
    visible: opacity > 0
    opacity: shown && text.length > 0 ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: 120
        }
    }

    Text {
        id: label

        anchors.centerIn: parent
        text: rootPlacesKeyCap.text
        color: rootPlacesKeyCap.pt.primaryTextColor
        font.family: rootPlacesKeyCap.pt.monoFontFamily
        font.pixelSize: rootPlacesKeyCap.pt.metaPixelSize
    }
}
