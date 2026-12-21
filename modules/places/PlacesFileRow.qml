import QtQuick

// A line in a place's list: an icon or a light, the name, and a word on the right.
// `more` is the detail that only shows for the row you are on.
Rectangle {
    id: rootPlacesFileRow

    required property QtObject pt
    property string tag: ""
    property color tagColor: pt.accentColor
    // A light instead of the icon: on or off.
    property bool light: false
    property bool lit: false
    property bool faded: false
    property string path: ""
    property color pathColor: pt.primaryTextColor
    property string trailing: ""
    property string more: ""
    property bool selected: false

    signal clicked

    width: parent ? parent.width : 0
    height: pt.pageRowHeight
    radius: pt.rowRadius
    color: selected ? pt.selectedRowColor : mouse.containsMouse ? pt.hoveredRowColor : "transparent"

    Text {
        visible: !rootPlacesFileRow.light
        x: 10
        width: 20
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: rootPlacesFileRow.tag
        color: rootPlacesFileRow.tagColor
        font.family: rootPlacesFileRow.pt.monoFontFamily
        font.pixelSize: 18
    }

    Rectangle {
        visible: rootPlacesFileRow.light
        x: 16
        width: 9
        height: 9
        radius: 4.5
        anchors.verticalCenter: parent.verticalCenter
        color: rootPlacesFileRow.lit ? rootPlacesFileRow.pt.successColor : "transparent"
        border.width: rootPlacesFileRow.lit ? 0 : 1.5
        border.color: rootPlacesFileRow.pt.secondaryTextColor
    }

    Text {
        id: name

        x: 42
        width: Math.min(implicitWidth, parent.width - x - (trailingText.implicitWidth > 0 ? trailingText.implicitWidth + 22 : 10))
        anchors.verticalCenter: parent.verticalCenter
        text: rootPlacesFileRow.path
        textFormat: Text.PlainText
        color: rootPlacesFileRow.pathColor
        opacity: rootPlacesFileRow.faded ? 0.55 : 1
        font.pixelSize: rootPlacesFileRow.pt.rowPixelSize
        elide: Text.ElideRight
    }

    Text {
        anchors {
            left: name.right
            leftMargin: 14
            right: trailingText.left
            rightMargin: 12
            baseline: name.baseline
        }
        visible: rootPlacesFileRow.selected || mouse.containsMouse
        horizontalAlignment: Text.AlignRight
        text: rootPlacesFileRow.more
        textFormat: Text.PlainText
        color: rootPlacesFileRow.pt.secondaryTextColor
        font.pixelSize: rootPlacesFileRow.pt.quietPixelSize
        elide: Text.ElideRight
    }

    Text {
        id: trailingText

        anchors {
            right: parent.right
            rightMargin: 10
            baseline: name.baseline
        }
        text: rootPlacesFileRow.trailing
        color: rootPlacesFileRow.pt.secondaryTextColor
        font.pixelSize: rootPlacesFileRow.pt.quietPixelSize
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootPlacesFileRow.clicked()
    }
}
