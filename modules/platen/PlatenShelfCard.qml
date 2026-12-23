import QtQuick

// One of the cards of the full-screen shelf. Quickshell does not find this as an inline
// component of PlatenShelf, so it is a file.
Rectangle {
    id: rootPlatenShelfCard

    required property var shelf
    required property int slot

    property real startY: shelf.cardsY

    y: startY + shelf.riseAt(slot)
    height: shelf.cardsHeight
    visible: shelf.paged
    opacity: shelf.shownAt(slot)
    radius: 28
    color: shelf.pt.cardColor || "transparent"
    border.color: shelf.pt.helpLineColor
}
