import QtQuick
import QtQuick.Effects

// Project icon: a themed (usually symbolic) icon tinted to `color` (or in its
// own colours when `tint` is false), else the config's nerd-font glyph, else
// the first letter of the name.
Item {
    id: rootPlacesIcon

    property string source: ""
    property string glyph: ""
    property string name: ""
    property color color: "white"
    property string fontFamily: ""
    property bool tint: true

    Image {
        id: image

        anchors.fill: parent
        source: rootPlacesIcon.source
        sourceSize.width: width * 2
        sourceSize.height: height * 2
        fillMode: Image.PreserveAspectFit
        // Off the UI thread: a synchronous SVG load per row was a visible stall.
        asynchronous: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: image
        visible: image.status === Image.Ready
        colorization: rootPlacesIcon.tint ? 1 : 0
        colorizationColor: rootPlacesIcon.color
        brightness: rootPlacesIcon.tint ? 1 : 0
    }

    Text {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready
        text: rootPlacesIcon.glyph.length > 0 ? rootPlacesIcon.glyph : rootPlacesIcon.name.slice(0, 1).toUpperCase()
        color: rootPlacesIcon.color
        font.family: rootPlacesIcon.fontFamily
        font.pixelSize: rootPlacesIcon.height * 0.72
        font.bold: rootPlacesIcon.glyph.length === 0
    }
}
