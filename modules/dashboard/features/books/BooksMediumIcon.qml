import QtQuick

// The medium (audio, ebook, book) as a small coloured Nerd Font glyph.
Text {
    id: rootBooksMediumIcon

    required property QtObject block
    property string medium: "other"

    width: 20
    text: block.mediumIcons[medium] || block.mediumIcons.other
    color: block.mediumColor(medium)
    font.family: block.iconFont
    font.pixelSize: block.dt.bodyPixelSize
}
