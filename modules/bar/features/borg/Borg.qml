import QtQuick
import Quickshell
import Quickshell.Io
import "../../../../components" as Components

Components.QreepModule {
    id: rootBorg

    required property QtObject service

    tooltipTitle: "Borg"
    tooltipContent: service.summary + "\nClick: status, Back up now"
    tooltipStyle: service.className === "ok" ? "normal" : "warning"

    // The last facts read for the hover card; read again on each hover.
    property var facts: null

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: BorgTooltip {
        bt: rootBorg.theme.modules.bar.borg
        backupTheme: rootBorg.theme.modules.backup
        service: rootBorg.service
        facts: rootBorg.facts
    }

    // backup.py reads local files and the journal only, never borg, so a hover can afford it.
    Process {
        id: factsReader

        command: ["python3", Quickshell.shellDir + "/tools/backup/backup.py", "overview"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    rootBorg.facts = JSON.parse(text);
                } catch (error) {
                    console.warn("borg tooltip: backup.py gave no JSON:", error);
                }
            }
        }
    }

    Connections {
        target: rootBorg

        function onTooltipShowRequested() {
            if (!factsReader.running)
                factsReader.running = true;
        }
    }

    transformOrigin: Item.Center

    function pulse() {
        pulseAnimation.restart();
    }

    function shake() {
        shakeAnimation.restart();
    }

    Connections {
        target: rootBorg.service

        function onPulseRequested() {
            rootBorg.pulse();
        }

        function onShakeRequested() {
            rootBorg.shake();
        }
    }

    Item {
        id: borgTextWrapper

        implicitWidth: borgText.implicitWidth
        implicitHeight: borgText.implicitHeight
        transformOrigin: Item.Center

        Text {
            id: borgText

            text: rootBorg.service.text
            color: rootBorg.theme.modules.bar.borg.classColor(rootBorg.service.className)
            font.family: rootBorg.theme.iconFontFamily
            font.pixelSize: rootBorg.theme.modules.bar.borg.iconPixelSize
        }
    }

    SequentialAnimation {
        id: pulseAnimation

        ParallelAnimation {
            NumberAnimation {
                target: rootBorg
                property: "scale"
                from: 1
                to: rootBorg.theme.modules.bar.borg.pulseScale
                duration: rootBorg.theme.modules.bar.borg.pulseOutDuration
                easing.type: Easing.OutCubic
            }

            RotationAnimation {
                target: borgTextWrapper
                from: 0
                to: rootBorg.theme.modules.bar.borg.pulseRotation
                duration: rootBorg.theme.modules.bar.borg.pulseOutDuration
                direction: RotationAnimation.Clockwise
                easing.type: Easing.OutCubic
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: rootBorg
                property: "scale"
                from: rootBorg.theme.modules.bar.borg.pulseScale
                to: rootBorg.theme.modules.bar.borg.pulseSettleScale
                duration: rootBorg.theme.modules.bar.borg.pulseSettleDuration
                easing.type: Easing.InOutCubic
            }

            RotationAnimation {
                target: borgTextWrapper
                from: rootBorg.theme.modules.bar.borg.pulseRotation
                to: -rootBorg.theme.modules.bar.borg.pulseRotationSettle
                duration: rootBorg.theme.modules.bar.borg.pulseSettleDuration
                easing.type: Easing.InOutCubic
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: rootBorg
                property: "scale"
                from: rootBorg.theme.modules.bar.borg.pulseSettleScale
                to: 1
                duration: rootBorg.theme.modules.bar.borg.pulseInDuration
                easing.type: Easing.OutCubic
            }

            RotationAnimation {
                target: borgTextWrapper
                from: -rootBorg.theme.modules.bar.borg.pulseRotationSettle
                to: 0
                duration: rootBorg.theme.modules.bar.borg.pulseInDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    SequentialAnimation {
        id: shakeAnimation

        ParallelAnimation {
            NumberAnimation {
                target: borgTextWrapper
                property: "x"
                from: 0
                to: -rootBorg.theme.modules.bar.borg.shakeDistance
                duration: rootBorg.theme.modules.bar.borg.shakeStepDuration
                easing.type: Easing.OutCubic
            }

            RotationAnimation {
                target: borgTextWrapper
                from: 0
                to: -rootBorg.theme.modules.bar.borg.shakeRotation
                duration: rootBorg.theme.modules.bar.borg.shakeStepDuration
                easing.type: Easing.OutCubic
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: borgTextWrapper
                property: "x"
                to: rootBorg.theme.modules.bar.borg.shakeDistance
                duration: rootBorg.theme.modules.bar.borg.shakeStepDuration * 2
                easing.type: Easing.InOutCubic
            }

            RotationAnimation {
                target: borgTextWrapper
                to: rootBorg.theme.modules.bar.borg.shakeRotation
                duration: rootBorg.theme.modules.bar.borg.shakeStepDuration * 2
                easing.type: Easing.InOutCubic
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: borgTextWrapper
                property: "x"
                to: 0
                duration: rootBorg.theme.modules.bar.borg.shakeStepDuration
                easing.type: Easing.OutCubic
            }

            RotationAnimation {
                target: borgTextWrapper
                to: 0
                duration: rootBorg.theme.modules.bar.borg.shakeStepDuration
                easing.type: Easing.OutCubic
            }
        }
    }
}
