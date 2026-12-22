import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// One clipboard entry on the deck, drawn as what it is: a colour is the whole card,
// an image fills it, code sits in a darker monospace well, text is just text. Under
// it a quiet line says what it is and how old. Pin and delete show on hover.
// Only Quickshell.Widgets, for the rounded picture; an offscreen test can stand in
// a plain Rectangle for it.
Item {
    id: rootClipboardCard

    required property QtObject theme
    required property var entry
    property string imageSource: entry.imageSource || ""
    property bool imageReady: entry.imageReady === true || imageSource.length > 0
    property bool selected: false
    // "3 min ago", from the deck.
    property string age: ""

    readonly property QtObject ct: theme.modules.clipboard
    readonly property bool hovered: hoverHandler.hovered
    readonly property bool isColor: entry.type === "color"
    readonly property bool isImage: entry.type === "image"
    readonly property bool isCode: entry.type === "code"
    readonly property bool pictureShown: isImage && imageReady && picture.status === Image.Ready
    readonly property color inkColor: isColor ? readableTextColor(entry.color) : ct.primaryTextColor
    readonly property color quietColor: isColor ? Qt.rgba(inkColor.r, inkColor.g, inkColor.b, 0.7) : ct.secondaryTextColor

    signal clicked
    signal starRequested
    signal deleteRequested

    width: ct.cardWidth
    height: ct.cardHeight

    HoverHandler {
        id: hoverHandler
    }

    // A soft glow under the selected card.
    RectangularShadow {
        anchors.fill: surface
        radius: surface.radius
        blur: 28
        spread: 2
        color: rootClipboardCard.ct.cardGlowColor
        opacity: rootClipboardCard.selected ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: rootClipboardCard.ct.selectDuration
            }
        }
    }

    Rectangle {
        id: surface

        anchors.fill: parent
        radius: rootClipboardCard.ct.cardRadius
        color: rootClipboardCard.isColor ? rootClipboardCard.entry.color : rootClipboardCard.ct.cardColor
        border.width: rootClipboardCard.selected ? 2 : 1
        border.color: rootClipboardCard.selected ? rootClipboardCard.ct.selectedBorderColor : rootClipboardCard.ct.borderColor
        clip: true

        Behavior on border.color {
            ColorAnimation {
                duration: rootClipboardCard.ct.selectDuration
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: rootClipboardCard.clicked()
        }

        // --- an image fills the card, cut to its rounded corners ---
        ClippingRectangle {
            id: pictureClip

            anchors.fill: parent
            // Inside the border, so the selected card's border stays whole.
            anchors.margins: surface.border.width
            radius: rootClipboardCard.ct.cardRadius - surface.border.width
            color: "transparent"
            visible: rootClipboardCard.pictureShown

            Image {
                id: picture

                anchors.fill: parent
                source: rootClipboardCard.isImage ? rootClipboardCard.imageSource : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                mipmap: true
            }

            Rectangle {
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                }
                height: rootClipboardCard.ct.footerHeight
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "transparent"
                    }

                    GradientStop {
                        position: 1
                        color: rootClipboardCard.ct.imageFooterColor
                    }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: rootClipboardCard.isImage && !rootClipboardCard.pictureShown
            width: parent.width - 32
            text: rootClipboardCard.imageReady ? "the picture did not load" : rootClipboardCard.imageMeta()
            color: rootClipboardCard.ct.secondaryTextColor
            font.pixelSize: rootClipboardCard.ct.bodyPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
        }

        // --- a colour is the card; its value large on it ---
        Text {
            visible: rootClipboardCard.isColor
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -8
            width: parent.width - 32
            text: rootClipboardCard.entry.preview.trim()
            color: rootClipboardCard.inkColor
            font.pixelSize: rootClipboardCard.ct.colorPixelSize
            font.weight: Font.Light
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 11
        }

        // --- code in a darker well ---
        Rectangle {
            visible: rootClipboardCard.isCode
            anchors.fill: parent
            anchors.margins: 10
            anchors.bottomMargin: rootClipboardCard.ct.footerHeight
            radius: rootClipboardCard.ct.cardRadius - 6
            color: rootClipboardCard.ct.codeWellColor

            Text {
                anchors.fill: parent
                anchors.margins: 10
                text: rootClipboardCard.entry.preview
                textFormat: Text.PlainText
                color: rootClipboardCard.ct.primaryTextColor
                font.family: "monospace"
                font.pixelSize: rootClipboardCard.ct.codePixelSize
                wrapMode: Text.WrapAnywhere
                elide: Text.ElideRight
                maximumLineCount: 8
            }
        }

        // --- text is text ---
        Text {
            visible: !rootClipboardCard.isCode && !rootClipboardCard.isColor && !rootClipboardCard.isImage
            anchors.fill: parent
            anchors.margins: 18
            anchors.bottomMargin: rootClipboardCard.ct.footerHeight
            text: rootClipboardCard.entry.preview
            textFormat: Text.PlainText
            color: rootClipboardCard.ct.primaryTextColor
            font.pixelSize: rootClipboardCard.entry.preview.length < 40 ? rootClipboardCard.ct.shortTextPixelSize : rootClipboardCard.ct.textPixelSize
            font.weight: rootClipboardCard.entry.preview.length < 40 ? Font.Light : Font.Normal
            lineHeight: 1.12
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: rootClipboardCard.entry.preview.length < 40 ? 3 : 7
        }

        // --- what it is and how old, along the bottom ---
        Row {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                leftMargin: 16
                rightMargin: 16
                bottomMargin: 11
            }
            spacing: 6

            Text {
                text: rootClipboardCard.iconForType(rootClipboardCard.entry.type)
                color: rootClipboardCard.pictureShown ? rootClipboardCard.ct.primaryTextColor : rootClipboardCard.quietColor
                font.family: rootClipboardCard.theme.iconFontFamily
                font.pixelSize: rootClipboardCard.ct.metaPixelSize + 1
            }

            Text {
                width: parent.width - 60
                // An image without its picture says its size in the middle already.
                text: [rootClipboardCard.pictureShown ? rootClipboardCard.imageMeta() : "", rootClipboardCard.entry.starred ? "pinned" : rootClipboardCard.age].filter(part => part.length > 0).join("  ·  ")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: rootClipboardCard.pictureShown ? rootClipboardCard.ct.primaryTextColor : rootClipboardCard.quietColor
                font.pixelSize: rootClipboardCard.ct.metaPixelSize
            }
        }
    }

    // A pin sits on the card's corner, like a pin.
    Text {
        visible: rootClipboardCard.entry.starred
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: -8
        anchors.rightMargin: 14
        text: "󰐃"
        color: rootClipboardCard.ct.pinColor
        font.family: rootClipboardCard.theme.iconFontFamily
        font.pixelSize: 22
        rotation: 20
    }

    // Pin and delete, only while the mouse is on the card.
    Row {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 10
        spacing: 6
        opacity: rootClipboardCard.hovered ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        Repeater {
            model: [
                { icon: rootClipboardCard.entry.starred ? "󰐃" : "󰤰", action: "star" },
                { icon: "󰆴", action: "delete" }
            ]

            Rectangle {
                required property var modelData

                width: 28
                height: 28
                radius: 14
                color: rootClipboardCard.ct.buttonColor

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.icon
                    color: rootClipboardCard.ct.primaryTextColor
                    font.family: rootClipboardCard.theme.iconFontFamily
                    font.pixelSize: 14
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: parent.modelData.action === "star" ? rootClipboardCard.starRequested() : rootClipboardCard.deleteRequested()
                }
            }
        }
    }

    function iconForType(type) {
        if (type === "image")
            return "󰋩";
        if (type === "code")
            return "󰅩";
        if (type === "color")
            return "󰏘";
        return "󰉿";
    }

    function imageMeta() {
        const parts = [];

        if (entry.imageDimensions && entry.imageDimensions.length > 0)
            parts.push(entry.imageDimensions);
        if (entry.imageMimeType && entry.imageMimeType.length > 0)
            parts.push(entry.imageMimeType.replace("image/", ""));
        return parts.join(" · ");
    }

    function srgbToLinear(value) {
        return value <= 0.03928 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4);
    }

    function relativeLuminance(color) {
        return 0.2126 * srgbToLinear(color.r) + 0.7152 * srgbToLinear(color.g) + 0.0722 * srgbToLinear(color.b);
    }

    // White or black, whichever reads better on the colour. A see-through colour
    // sits on the card behind it, so it counts as dark.
    function readableTextColor(backgroundColor) {
        if (backgroundColor.a < 0.5)
            return Qt.rgba(1, 1, 1, 1);

        const light = relativeLuminance(backgroundColor);
        return (1.05) / (light + 0.05) >= (light + 0.05) / 0.05 ? Qt.rgba(1, 1, 1, 1) : Qt.rgba(0, 0, 0, 1);
    }
}
