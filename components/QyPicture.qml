import QtQuick
import QtQuick.Effects

// The pictures that belong to a piece of text, as one small round one. QyPictureView makes
// it big. `pictures` is what tools/common/pictures.py says; one that cannot be shown is a sign.
Item {
    id: rootQyPicture

    property var pictures: []
    property int size: 36
    property color tone: "white"
    property color glassColor: Qt.alpha(tone, 0.16)
    property string iconFontFamily: ""
    // An icon for something else that opens, such as a diagram, when there are no pictures.
    property string glyph: ""
    // You are at it.
    property bool chosen: false
    // Where the big one grows out of.
    readonly property Item round: disc
    readonly property var first: pictures.length > 0 ? pictures[0] : null
    readonly property bool shown: first !== null && first.url.length > 0 && photo.status !== Image.Error

    signal clicked

    visible: pictures.length > 0 || glyph.length > 0
    width: size + (pictures.length > 1 ? Math.round(size * 0.22) : 0)
    height: size

    // There are more: they look out from behind.
    Rectangle {
        visible: rootQyPicture.pictures.length > 1
        x: parent.width - width
        anchors.verticalCenter: parent.verticalCenter
        width: rootQyPicture.size * 0.8
        height: width
        radius: width / 2
        color: rootQyPicture.glassColor
        border.width: 1.5
        border.color: Qt.alpha(rootQyPicture.tone, 0.45)
    }

    Item {
        id: disc

        width: rootQyPicture.size
        height: rootQyPicture.size
        scale: rootQyPicture.chosen ? 1.22 : mouse.containsMouse ? 1.1 : 1

        Behavior on scale {
            NumberAnimation {
                duration: 340
                easing.type: Easing.OutBack
            }
        }

        // Finer than its size: a map can be zoomed.
        Image {
            id: photo

            anchors.fill: parent
            visible: false
            source: rootQyPicture.first ? rootQyPicture.first.url : ""
            sourceSize.height: rootQyPicture.size * 3
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            layer.enabled: rootQyPicture.shown
            layer.smooth: true
            layer.textureSize: Qt.size(rootQyPicture.size * 3, rootQyPicture.size * 3)
        }

        Rectangle {
            id: shape

            anchors.fill: parent
            radius: width / 2
            visible: false
            layer.enabled: rootQyPicture.shown
            layer.smooth: true
            layer.textureSize: Qt.size(rootQyPicture.size * 3, rootQyPicture.size * 3)
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: rootQyPicture.glassColor
        }

        MultiEffect {
            anchors.fill: parent
            visible: rootQyPicture.shown && photo.status === Image.Ready
            source: photo
            autoPaddingEnabled: false
            maskEnabled: true
            maskSource: shape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Text {
            anchors.centerIn: parent
            visible: !rootQyPicture.shown
            text: rootQyPicture.glyph || "󰋮"
            color: rootQyPicture.tone
            font.family: rootQyPicture.iconFontFamily
            font.pixelSize: rootQyPicture.size * 0.5
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: rootQyPicture.chosen ? 2 : 1.5
            border.color: Qt.alpha(rootQyPicture.tone, rootQyPicture.chosen ? 1 : 0.55)
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootQyPicture.clicked()
    }
}
