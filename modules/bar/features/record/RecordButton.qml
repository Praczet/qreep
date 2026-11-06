import QtQuick as QQ
import "../../../../components" as Components

// One red dot, breathing, and the elapsed time. It exists only while
// wf-recorder is actually running, so it can't decorate anything.
Components.QreepModule {
    id: rootRecordButton

    required property QtObject service

    readonly property QtObject rt: theme.modules.record

    tooltipTitle: "Recording"
    tooltipContent: tooltipText()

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

    QQ.Timer {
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
                anchors.centerIn: parent
                width: parent.width / dot.scale
                height: width
                radius: width / 2
                color: rootRecordButton.rt.recordingColor
            }

            // The breath: slow out, slow back. The dot breathes only while
            // the pill is actually on screen and expanded.
            QQ.SequentialAnimation {
                running: rootRecordButton.visible && rootRecordButton.expandedPill
                loops: Animation.Infinite

                QQ.NumberAnimation {
                    target: dot
                    property: "scale"
                    to: rootRecordButton.rt.dotBreathScale
                    duration: rootRecordButton.rt.dotBreathDuration
                    easing.type: Easing.InOutQuad
                }

                QQ.NumberAnimation {
                    target: dot
                    property: "scale"
                    to: 1
                    duration: rootRecordButton.rt.dotBreathDuration
                    easing.type: Easing.InOutQuad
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
