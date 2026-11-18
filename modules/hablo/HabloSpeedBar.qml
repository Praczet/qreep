import QtQuick
import "../../components" as Components

// Under every task: say the word, sentence or definition again, and how fast. A preset list
// or plus and minus, both landing in the same remembered percentage, folded into one chip.
Item {
    id: rootHabloSpeedBar

    required property QtObject theme
    required property QtObject service
    required property var card
    property string interfaceLanguage: "fr"
    // Sentence and definition are clues while the panel is still hiding them.
    property bool locked: false
    // What can be played, and from which field of `card`. Lecture plays its story.
    readonly property var defaultFields: [
        { label: "word", field: "word" },
        { label: "sentence", field: "sentence" },
        { label: "definition", field: "definition" }
    ]
    property var fields: defaultFields

    readonly property QtObject st: theme.modules.hablo
    readonly property QtObject audio: service.audio
    readonly property var presets: [
        { label: "speedNormal", value: 100 },
        { label: "speedSlower", value: 85 },
        { label: "speedSlow", value: 70 },
        { label: "speedSlowest", value: 50 }
    ]
    readonly property var presetLabels: presets.map(preset => t(preset.label))
    readonly property string currentLabel: {
        const match = presets.find(preset => preset.value === audio.speed);

        return match ? t(match.label) : "";
    }

    height: st.languageButtonHeight

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: rootHabloSpeedBar.st.accentKeySpacing

        Repeater {
            model: rootHabloSpeedBar.fields

            Rectangle {
                id: playButton

                required property var modelData
                readonly property bool usable: modelData.field === "word" || !rootHabloSpeedBar.locked

                width: playLabel.implicitWidth + rootHabloSpeedBar.st.sectionSpacing
                height: rootHabloSpeedBar.st.languageButtonHeight
                radius: rootHabloSpeedBar.st.controlRadius
                color: playHover.hovered && usable ? rootHabloSpeedBar.st.hoverColor : "transparent"
                opacity: usable ? 1 : rootHabloSpeedBar.st.usedKeyOpacity
                border.width: 1
                border.color: rootHabloSpeedBar.st.borderColor

                HoverHandler {
                    id: playHover

                    cursorShape: playButton.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                }

                TapHandler {
                    enabled: playButton.usable
                    onTapped: {
                        if (rootHabloSpeedBar.card)
                            rootHabloSpeedBar.audio.say(rootHabloSpeedBar.card[playButton.modelData.field]);
                    }
                }

                Text {
                    id: playLabel

                    anchors.centerIn: parent
                    text: "▶ " + rootHabloSpeedBar.t(playButton.modelData.label)
                    color: rootHabloSpeedBar.st.secondaryTextColor
                    font.pixelSize: rootHabloSpeedBar.st.headerPixelSize
                }
            }
        }

        Text {
            visible: rootHabloSpeedBar.audio.missing
            anchors.verticalCenter: parent.verticalCenter
            text: rootHabloSpeedBar.t("noAudio")
            color: rootHabloSpeedBar.st.nearColor
            font.pixelSize: rootHabloSpeedBar.st.headerPixelSize
        }
    }

    // Folded to one chip: N at normal speed, the percentage otherwise. Hover or
    // click slides the presets and the stepper out to the left; a click keeps
    // them out until the next click.
    Item {
        id: fold

        property bool pinned: false
        property bool hovered: false
        readonly property bool open: pinned || hovered

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: rootHabloSpeedBar.st.languageButtonHeight + 8
        width: speedChip.width + (open ? controls.implicitWidth + rootHabloSpeedBar.st.accentKeySpacing : 0)
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: rootHabloSpeedBar.st.speedFoldDuration
                easing.type: Easing.OutCubic
            }
        }

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    foldClose.stop();
                    fold.hovered = true;
                } else {
                    foldClose.restart();
                }
            }
        }

        // A short grace period, so reaching for a button does not fold it away.
        Timer {
            id: foldClose

            interval: rootHabloSpeedBar.st.speedFoldCloseDelay
            onTriggered: fold.hovered = false
        }

        Row {
            id: controls

            anchors.right: speedChip.left
            anchors.rightMargin: rootHabloSpeedBar.st.accentKeySpacing
            anchors.verticalCenter: parent.verticalCenter
            spacing: rootHabloSpeedBar.st.accentKeySpacing
            opacity: fold.open ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: rootHabloSpeedBar.st.speedFoldDuration
                }
            }

            Components.QySegmented {
                anchors.verticalCenter: parent.verticalCenter
                tokens: rootHabloSpeedBar.theme.modules.qyui
                options: rootHabloSpeedBar.presetLabels
                current: rootHabloSpeedBar.currentLabel
                onPicked: option => rootHabloSpeedBar.audio.setSpeed(rootHabloSpeedBar.presets[rootHabloSpeedBar.presetLabels.indexOf(option)].value)
            }

            Components.QyStepper {
                anchors.verticalCenter: parent.verticalCenter
                tokens: rootHabloSpeedBar.theme.modules.qyui
                value: rootHabloSpeedBar.audio.speed
                minimum: rootHabloSpeedBar.st.audioMinSpeed
                maximum: rootHabloSpeedBar.st.audioMaxSpeed
                step: rootHabloSpeedBar.st.audioSpeedStep
                onStepped: value => rootHabloSpeedBar.audio.setSpeed(value)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "%"
                color: rootHabloSpeedBar.st.secondaryTextColor
                font.pixelSize: rootHabloSpeedBar.st.headerPixelSize
            }
        }

        Rectangle {
            id: speedChip

            readonly property bool normal: rootHabloSpeedBar.audio.speed === rootHabloSpeedBar.st.audioDefaultSpeed

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(rootHabloSpeedBar.st.languageButtonHeight + 8, chipLabel.implicitWidth + rootHabloSpeedBar.st.sectionSpacing)
            height: rootHabloSpeedBar.st.languageButtonHeight + 4
            radius: rootHabloSpeedBar.st.controlRadius
            color: fold.pinned ? rootHabloSpeedBar.st.levelActiveColor : chipHover.hovered ? rootHabloSpeedBar.st.hoverColor : "transparent"
            border.width: 1
            border.color: fold.open ? rootHabloSpeedBar.st.accentColor : rootHabloSpeedBar.st.borderColor

            HoverHandler {
                id: chipHover

                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: fold.pinned = !fold.pinned
            }

            Text {
                id: chipLabel

                anchors.centerIn: parent
                text: speedChip.normal ? "N" : rootHabloSpeedBar.audio.speed + "%"
                color: speedChip.normal ? rootHabloSpeedBar.st.secondaryTextColor : rootHabloSpeedBar.st.accentColor
                font.pixelSize: rootHabloSpeedBar.st.headerPixelSize
                font.bold: true
            }
        }
    }
}
