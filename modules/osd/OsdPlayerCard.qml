import QtQuick
import Quickshell.Widgets

// What the media keys show: the cover, the track, and a small sign for what was pressed.
Item {
    id: rootOsdPlayerCard

    required property QtObject theme
    // { title, artist, art, action: "play" | "pause" | "next" | "prev" | "" }
    required property var track
    property real maxWidth: st.playerMaxWidth
    readonly property QtObject st: theme.modules.osd
    readonly property bool paused: track.action === "pause"
    readonly property var signs: ({
            "play": "\uf04b",
            "pause": "\uf04c",
            "next": "\uf051",
            "prev": "\uf048"
        })
    // Everything beside the text.
    readonly property real sides: st.playerPadding * 2 + 4 + st.playerCoverSize + st.playerSpacing * 2 + st.playerSignSize

    implicitWidth: Math.min(maxWidth, Math.max(st.playerMinWidth, sides + Math.ceil(Math.max(titleText.implicitWidth, artistText.visible ? artistText.implicitWidth : 0))))
    implicitHeight: st.playerCoverSize + st.playerPadding * 2

    ClippingRectangle {
        id: cover

        x: rootOsdPlayerCard.st.playerPadding
        anchors.verticalCenter: parent.verticalCenter
        width: rootOsdPlayerCard.st.playerCoverSize
        height: width
        radius: rootOsdPlayerCard.st.playerCoverRadius
        color: rootOsdPlayerCard.st.playerSoftColor

        Text {
            anchors.centerIn: parent
            visible: art.status !== Image.Ready
            text: "\uf001"
            color: rootOsdPlayerCard.st.secondaryTextColor
            font.family: rootOsdPlayerCard.theme.iconFontFamily
            font.pixelSize: 56
        }

        Image {
            id: art

            anchors.fill: parent
            source: rootOsdPlayerCard.track.art || ""
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: rootOsdPlayerCard.paused ? 0.55 : 1
        }
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: rootOsdPlayerCard.st.playerSpacing
        anchors.right: sign.left
        anchors.rightMargin: rootOsdPlayerCard.st.playerSpacing
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            id: titleText

            width: parent.width
            text: rootOsdPlayerCard.track.title
            textFormat: Text.PlainText
            color: rootOsdPlayerCard.st.primaryTextColor
            font.pixelSize: rootOsdPlayerCard.st.playerTitlePixelSize
            font.weight: Font.Medium
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 2
        }

        Text {
            id: artistText

            width: parent.width
            visible: text.length > 0
            text: rootOsdPlayerCard.track.artist
            textFormat: Text.PlainText
            color: rootOsdPlayerCard.st.secondaryTextColor
            font.pixelSize: rootOsdPlayerCard.st.playerArtistPixelSize
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 2
        }
    }

    Rectangle {
        id: sign

        anchors.right: parent.right
        anchors.rightMargin: rootOsdPlayerCard.st.playerPadding + 4
        anchors.verticalCenter: parent.verticalCenter
        width: rootOsdPlayerCard.st.playerSignSize
        height: width
        radius: width / 2
        visible: rootOsdPlayerCard.track.action !== ""
        color: rootOsdPlayerCard.st.playerSoftColor

        Text {
            anchors.centerIn: parent
            // A triangle looks left of centre when it is centred.
            anchors.horizontalCenterOffset: rootOsdPlayerCard.track.action === "play" ? 2 : 0
            text: rootOsdPlayerCard.signs[rootOsdPlayerCard.track.action] || ""
            color: rootOsdPlayerCard.st.accentColor
            font.family: rootOsdPlayerCard.theme.iconFontFamily
            font.pixelSize: rootOsdPlayerCard.st.playerSignPixelSize
        }
    }
}
