import QtQuick
import "../../../../components" as Components

Components.QreepModule {
    id: rootMprisButton

    required property QtObject service
    readonly property real noteStartX: theme.modules.bar.pill.horizontalPadding / 2 + theme.modules.bar.mpris.noteLayerWidth / 2
    readonly property real noteStartY: height / 2

    tooltipTitle: rootMprisButton.service.tooltipTitle
    tooltipContent: ""
    clip: rootMprisButton.collapsedPill && !rootMprisButton.expandedPill

    Item {
        id: pillContent

        implicitWidth: pillRow.implicitWidth
        implicitHeight: pillRow.implicitHeight

        Row {
            id: pillRow

            spacing: rootMprisButton.theme.modules.bar.mpris.pillContentSpacing
            anchors.verticalCenter: parent.verticalCenter

            Item {
                id: iconLayer

                width: Math.max(playbackIcon.implicitWidth, rootMprisButton.theme.modules.bar.mpris.noteLayerWidth)
                height: playbackIcon.implicitHeight

                Text {
                    id: playbackIcon

                    anchors.centerIn: parent
                    text: rootMprisButton.service.playbackStateIcon
                    color: rootMprisButton.theme.modules.bar.primaryTextColor
                    font.family: rootMprisButton.theme.iconFontFamily
                    font.pixelSize: rootMprisButton.theme.modules.bar.mpris.pillIconPixelSize
                }
            }

            Text {
                width: rootMprisButton.theme.modules.bar.mpris.pillAlbumWidth
                text: rootMprisButton.service.album
                color: rootMprisButton.theme.modules.bar.secondaryTextColor
                elide: Text.ElideRight
                font.pixelSize: rootMprisButton.theme.modules.bar.mpris.pillMutedTextPixelSize
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                width: rootMprisButton.theme.modules.bar.mpris.pillTitleWidth
                text: rootMprisButton.service.title
                color: rootMprisButton.theme.modules.bar.primaryTextColor
                elide: Text.ElideRight
                font.pixelSize: rootMprisButton.theme.modules.bar.mpris.pillTextPixelSize
                horizontalAlignment: Text.AlignHCenter
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                width: rootMprisButton.theme.modules.bar.mpris.pillArtistWidth
                text: rootMprisButton.service.artists
                color: rootMprisButton.theme.modules.bar.secondaryTextColor
                elide: Text.ElideRight
                font.pixelSize: rootMprisButton.theme.modules.bar.mpris.pillMutedTextPixelSize
                horizontalAlignment: Text.AlignRight
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    overlay: Item {
        id: noteLayer

        property real elapsed: 0

        anchors.fill: parent
        clip: false
        visible: rootMprisButton.theme.modules.bar.mpris.animatePlayingNotes && rootMprisButton.service.isPlaying

        Timer {
            interval: rootMprisButton.theme.modules.bar.mpris.noteStepInterval
            repeat: true
            running: noteLayer.visible
            onTriggered: noteLayer.elapsed += interval
        }

        Repeater {
            model: 3

            Text {
                id: note

                readonly property int noteIndex: index
                property real drift: 0
                property real peakOpacity: 0.45
                property real spinFrom: 0
                property real spinTo: 0
                readonly property int travelDuration: rootMprisButton.theme.modules.bar.mpris.noteFadeDuration

                function randomize() {
                    drift = -14 + Math.random() * 28;
                    peakOpacity = 0.25 + Math.random() * 0.45;
                    spinFrom = -22 + Math.random() * 44;
                    spinTo = spinFrom + (Math.random() > 0.5 ? 1 : -1) * (26 + Math.random() * 44);
                }

                // Each note rests for its stagger, then floats up and fades.
                readonly property int restDuration: noteIndex * rootMprisButton.theme.modules.bar.mpris.noteStaggerDuration
                readonly property int cycleDuration: restDuration + travelDuration
                readonly property int cycle: Math.floor(noteLayer.elapsed / cycleDuration)
                readonly property real travelled: Math.max(0, noteLayer.elapsed % cycleDuration - restDuration)
                readonly property real progress: travelled / travelDuration
                readonly property real eased: (1 - Math.cos(Math.PI * progress)) / 2

                onCycleChanged: randomize()

                x: rootMprisButton.noteStartX + drift * eased
                y: rootMprisButton.noteStartY - (rootMprisButton.noteStartY + rootMprisButton.theme.modules.bar.mpris.notePixelSize) * (1 - Math.pow(1 - progress, 3))
                text: noteIndex === 1 ? "♫" : "♪"
                color: rootMprisButton.theme.modules.bar.primaryTextColor
                opacity: peakOpacity * Math.min(1, travelled / 200) * (1 - progress)
                rotation: spinFrom + (spinTo - spinFrom) * eased
                font.pixelSize: rootMprisButton.theme.modules.bar.mpris.notePixelSize

                Component.onCompleted: randomize()
            }
        }
    }
}
