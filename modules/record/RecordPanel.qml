import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: rootRecordPanel

    required property QtObject theme
    required property QtObject service
    property string initialMode: "region"
    property bool presented: false

    signal accepted(string mode)
    signal cancelled

    implicitWidth: screen.width
    implicitHeight: screen.height

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    WlrLayershell.namespace: "qreep-blurred-record"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var rt: theme.modules.record
    property var modes: ["region", "output"]
    property int modeIndex: modes.indexOf(initialMode) >= 0 ? modes.indexOf(initialMode) : 0

    Component.onCompleted: {
        modeIndex = modes.indexOf(initialMode) >= 0 ? modes.indexOf(initialMode) : 0;
        enterTimer.start();
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: rootRecordPanel.cancelled()
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        onActivated: rootRecordPanel.submit()
    }

    Shortcut {
        sequence: "Enter"
        context: Qt.WindowShortcut
        onActivated: rootRecordPanel.submit()
    }

    Shortcut {
        sequence: "Left"
        context: Qt.WindowShortcut
        onActivated: rootRecordPanel.stepMode(-1)
    }

    Shortcut {
        sequence: "Right"
        context: Qt.WindowShortcut
        onActivated: rootRecordPanel.stepMode(1)
    }

    Shortcut {
        sequence: "Space"
        context: Qt.WindowShortcut
        onActivated: rootRecordPanel.service.setAudio(rootRecordPanel.service.audioChoices.next(rootRecordPanel.service.audio))
    }

    function stepMode(delta) {
        modeIndex = (modeIndex + delta + modes.length) % modes.length;
    }

    function submit() {
        accepted(modes[modeIndex]);
    }

    Timer {
        id: enterTimer

        interval: 16
        repeat: false
        onTriggered: rootRecordPanel.presented = true
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootRecordPanel.cancelled()
    }

    Rectangle {
        id: panel

        width: Math.min(rootRecordPanel.rt.panelWidth, rootRecordPanel.width - rootRecordPanel.rt.screenMargin * 2)
        height: content.implicitHeight + rootRecordPanel.rt.panelPadding * 2
        anchors.centerIn: parent
        radius: rootRecordPanel.rt.panelRadius
        color: rootRecordPanel.rt.panelColor
        border.width: 1
        border.color: rootRecordPanel.rt.borderColor
        opacity: rootRecordPanel.presented ? 1 : 0
        scale: rootRecordPanel.presented ? 1 : 0.97

        Behavior on opacity {
            NumberAnimation {
                duration: rootRecordPanel.rt.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: rootRecordPanel.rt.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: mouse => mouse.accepted = true
        }

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootRecordPanel.rt.panelPadding
            }
            spacing: rootRecordPanel.rt.sectionSpacing

            Text {
                width: parent.width
                text: "Record"
                color: rootRecordPanel.rt.primaryTextColor
                font.pixelSize: rootRecordPanel.rt.titlePixelSize
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
            }

            Row {
                width: parent.width
                height: rootRecordPanel.rt.fieldHeight
                spacing: rootRecordPanel.rt.rowSpacing

                Text {
                    width: rootRecordPanel.rt.labelWidth
                    height: parent.height
                    text: "Mode:"
                    color: rootRecordPanel.rt.primaryTextColor
                    font.pixelSize: rootRecordPanel.rt.bodyPixelSize
                    verticalAlignment: Text.AlignVCenter
                }

                Row {
                    id: modeRow

                    height: parent.height
                    spacing: rootRecordPanel.rt.rowSpacing

                    Repeater {
                        model: rootRecordPanel.modes

                        Rectangle {
                            required property string modelData
                            required property int index

                            readonly property bool selected: rootRecordPanel.modeIndex === index

                            width: rootRecordPanel.rt.modeButtonWidth
                            height: parent.height
                            radius: rootRecordPanel.rt.controlRadius
                            color: selected ? rootRecordPanel.rt.selectedColor : modeHover.hovered ? rootRecordPanel.rt.hoverColor : rootRecordPanel.rt.controlColor
                            border.width: selected ? 1 : 0
                            border.color: rootRecordPanel.rt.focusBorderColor

                            HoverHandler {
                                id: modeHover
                            }

                            TapHandler {
                                onTapped: rootRecordPanel.modeIndex = index
                            }

                            Text {
                                anchors.centerIn: parent
                                text: modelData === "output" ? "Whole output" : "Region"
                                color: selected ? rootRecordPanel.rt.accentColor : rootRecordPanel.rt.secondaryTextColor
                                font.pixelSize: rootRecordPanel.rt.bodyPixelSize
                                font.bold: selected
                            }
                        }
                    }
                }
            }

            Row {
                width: parent.width
                height: rootRecordPanel.rt.fieldHeight
                spacing: rootRecordPanel.rt.rowSpacing

                Text {
                    width: rootRecordPanel.rt.labelWidth
                    height: parent.height
                    text: "Audio:"
                    color: rootRecordPanel.rt.primaryTextColor
                    font.pixelSize: rootRecordPanel.rt.bodyPixelSize
                    verticalAlignment: Text.AlignVCenter
                }

                Repeater {
                    model: rootRecordPanel.service.audioChoices.choices

                    Rectangle {
                        id: audioButton

                        required property var modelData
                        readonly property bool selected: rootRecordPanel.service.audio === modelData.id

                        width: rootRecordPanel.rt.audioButtonWidth
                        height: parent.height
                        radius: rootRecordPanel.rt.controlRadius
                        color: selected ? rootRecordPanel.rt.selectedColor : audioHover.hovered ? rootRecordPanel.rt.hoverColor : rootRecordPanel.rt.controlColor
                        border.width: selected ? 1 : 0
                        border.color: rootRecordPanel.rt.focusBorderColor

                        HoverHandler {
                            id: audioHover
                        }

                        TapHandler {
                            onTapped: rootRecordPanel.service.setAudio(audioButton.modelData.id)
                        }

                        Text {
                            anchors.centerIn: parent
                            text: audioButton.modelData.label
                            color: audioButton.selected ? rootRecordPanel.rt.accentColor : rootRecordPanel.rt.secondaryTextColor
                            font.pixelSize: rootRecordPanel.rt.bodyPixelSize
                            font.bold: audioButton.selected
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Enter starts, Escape cancels. Left and Right: mode. Space: audio.\nA region is picked with slurp after this panel closes."
                color: rootRecordPanel.rt.secondaryTextColor
                font.pixelSize: rootRecordPanel.rt.metaPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Item {
                width: parent.width
                height: rootRecordPanel.rt.buttonHeight

                Row {
                    anchors.right: parent.right
                    height: parent.height
                    spacing: rootRecordPanel.rt.rowSpacing

                    Rectangle {
                        width: rootRecordPanel.rt.buttonWidth
                        height: parent.height
                        radius: rootRecordPanel.rt.controlRadius
                        color: cancelHover.hovered ? rootRecordPanel.rt.hoverColor : rootRecordPanel.rt.controlColor

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: rootRecordPanel.rt.primaryTextColor
                            font.pixelSize: rootRecordPanel.rt.bodyPixelSize
                        }

                        HoverHandler {
                            id: cancelHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: rootRecordPanel.cancelled()
                        }
                    }

                    Rectangle {
                        width: rootRecordPanel.rt.buttonWidth
                        height: parent.height
                        radius: rootRecordPanel.rt.controlRadius
                        color: recordHover.hovered ? rootRecordPanel.rt.hoverColor : rootRecordPanel.rt.selectedColor
                        border.width: 1
                        border.color: rootRecordPanel.rt.focusBorderColor

                        Text {
                            anchors.centerIn: parent
                            text: "Record"
                            color: rootRecordPanel.rt.accentColor
                            font.pixelSize: rootRecordPanel.rt.bodyPixelSize
                            font.weight: Font.DemiBold
                        }

                        HoverHandler {
                            id: recordHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: rootRecordPanel.submit()
                        }
                    }
                }
            }
        }
    }
}
