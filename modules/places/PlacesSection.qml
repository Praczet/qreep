import QtQuick

// A titled list on a place's page: a heading and rows, no box around them. Children go
// into a Column.
Item {
    id: rootPlacesSection

    required property QtObject pt
    property string title: ""
    property string subtitle: ""
    // Keyboard: the Alt+number that jumps here, whether to show it, and whether it has focus.
    property string shortcut: ""
    property bool showKey: false
    property bool focused: false
    default property alias content: body.data

    implicitHeight: body.y + body.implicitHeight

    Text {
        id: titleText

        text: rootPlacesSection.title
        color: rootPlacesSection.focused ? rootPlacesSection.pt.accentColor : rootPlacesSection.pt.primaryTextColor
        font.pixelSize: rootPlacesSection.pt.tabPixelSize
        font.weight: Font.DemiBold
    }

    Text {
        anchors {
            left: titleText.right
            leftMargin: 12
            right: parent.right
            baseline: titleText.baseline
        }
        text: rootPlacesSection.subtitle
        color: rootPlacesSection.pt.secondaryTextColor
        font.pixelSize: rootPlacesSection.pt.quietPixelSize
        elide: Text.ElideMiddle
    }

    PlacesKeyCap {
        anchors.right: parent.right
        z: 1
        pt: rootPlacesSection.pt
        text: rootPlacesSection.shortcut
        shown: rootPlacesSection.showKey
    }

    Column {
        id: body

        y: rootPlacesSection.title.length > 0 ? titleText.height + 10 : 0
        width: parent.width
    }
}
