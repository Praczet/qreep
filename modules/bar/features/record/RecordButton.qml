import QtQuick
import "../../../../components" as Components

// One red dot, breathing, and the elapsed time. It exists only while
// wf-recorder is actually running, so it can't decorate anything.
Components.QreepModule {
    id: rootRecordButton

    required property QtObject service

    readonly property QtObject rt: theme.modules.record

    tooltipTitle: "Recording"
    tooltipContent: tooltipText()

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: RecordTooltip {
        rt: rootRecordButton.rt
        service: rootRecordButton.service
    }

    color: hovered ? theme.modules.bar.pill.hoverBackgroundColor : theme.modules.bar.pill.backgroundColor
    border.width: ackPulse.running ? 1 : 0
    border.color: rt.recordingColor

    // IPC-triggered state changes pulse the border once, quietly. The user
    // should see the command landed without the bar performing dinner theatre.
    Connections {
        target: rootRecordButton.service

        function onAcknowledged() {
            rootRecordButton.acknowledge();
        }
    }

    Timer {
        id: ackPulse

        interval: 260
        repeat: false
        running: false
        onTriggered: rootRecordButton.border.width = 0
    }

    function acknowledge() {
        border.width = 1;
        ackPulse.restart();
    }

    function tooltipText() {
        let text = service.stateText + "\n" + service.displayText;

        if (service.recording && service.filePath.length > 0)
            text += "\n" + service.filePath;

        return text;
    }

    Row {
        spacing: rootRecordButton.rt.pillContentSpacing

        Item {
            id: dot

            width: rootRecordButton.rt.dotDiameter
            height: width
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: rootRecordButton.rt.recordingColor
            }

            // The breath: swell and dim, then settle back. Only while the
            // pill is on screen and expanded; a stopped breath resets so a
            // collapsed pill never freezes mid-gasp.
            SequentialAnimation {
                running: rootRecordButton.visible && rootRecordButton.expandedPill
                loops: Animation.Infinite

                onRunningChanged: {
                    if (!running) {
                        dot.scale = 1;
                        dot.opacity = 1;
                    }
                }

                ParallelAnimation {
                    NumberAnimation {
                        target: dot
                        property: "scale"
                        to: rootRecordButton.rt.dotBreathScale
                        duration: rootRecordButton.rt.dotBreathDuration
                        easing.type: Easing.InOutQuad
                    }

                    NumberAnimation {
                        target: dot
                        property: "opacity"
                        to: rootRecordButton.rt.dotOpacityFloor
                        duration: rootRecordButton.rt.dotBreathDuration
                        easing.type: Easing.InOutQuad
                    }
                }

                ParallelAnimation {
                    NumberAnimation {
                        target: dot
                        property: "scale"
                        to: 1
                        duration: rootRecordButton.rt.dotBreathDuration
                        easing.type: Easing.InOutQuad
                    }

                    NumberAnimation {
                        target: dot
                        property: "opacity"
                        to: 1
                        duration: rootRecordButton.rt.dotBreathDuration
                        easing.type: Easing.InOutQuad
                    }
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootRecordButton.service.displayText
            color: rootRecordButton.theme.modules.bar.primaryTextColor
            font.pixelSize: rootRecordButton.rt.timePixelSize
            font.bold: true
        }
    }
}
