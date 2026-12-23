import QtQuick

// One of the two cards of the full-screen shelf. Quickshell does not find this as an inline
// component of PlatenShelf, so it is a file.
Rectangle {
    id: rootPlatenShelfCard

    required property var shelf
    required property int slot

    y: shelf.cardsY + shelf.riseAt(slot)
    height: shelf.cardsHeight
    visible: shelf.paged
    opacity: shelf.shownAt(slot)
    radius: 28
    color: shelf.pt.cardColor || "transparent"
    border.color: shelf.pt.helpLineColor
}
