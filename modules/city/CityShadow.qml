import QtQuick

// The shadow of something see-through: only around it, never behind it, where it would
// make the glass dirty. Fills the pane that throws it; put it before what the pane shows.
Item {
    id: rootCityShadow

    property real round: 0
    // How far from what is behind it: 0 lies flat and has none.
    property real lift: 1

    anchors.fill: parent

    Repeater {
        model: 9

        Rectangle {
            required property int index
            readonly property real out: (index + 1) * 2 * rootCityShadow.lift

            // It falls down and a little to the right.
            x: -out + 0.4 * out
            y: -out + 0.8 * out
            width: parent.width + 1.4 * out
            height: parent.height + 1.2 * out
            radius: rootCityShadow.round + out
            color: "transparent"
            border.width: 3
            border.color: Qt.rgba(0, 0, 0, 0.17 * rootCityShadow.lift * Math.pow(1 - index / 9, 1.5))
        }
    }
}
