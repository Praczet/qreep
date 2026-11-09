import QtQuick

// One cow per life. Each miss brings the saucer over the next cow and beams it
// up. Misses that arrive faster than the beam simply wait their turn.
Item {
    id: rootHabloSceneUfo

    required property QtObject st
    required property int stage
    required property int total
    required property bool lost
    required property bool won

    // Cows actually gone, which trails stage while the beam is busy.
    property int taken: 0
    property bool beamOn: false
    property real saucerX: (width - saucerWidth) / 2
    property real targetX: saucerX
    property real saucerLift: 0
    property real bob
    property real hop: 0

    readonly property int saucerWidth: 44
    readonly property int saucerHeight: 24
    readonly property int saucerTop: 6
    readonly property int cowWidth: 22
    readonly property int columns: Math.ceil(total / 2)
    // Column centres stay half a saucer from each edge, so hovering over the
    // outermost cow does not cut the saucer off.
    readonly property real cellWidth: columns > 1 ? (width - saucerWidth) / (columns - 1) : width
    // More lives means smaller cows, not a wider field.
    readonly property real cowScale: Math.min(1, (cellWidth - 3) / cowWidth)

    clip: true

    function homeX(index) {
        const center = columns > 1 ? saucerWidth / 2 + index % columns * cellWidth : width / 2;

        return center - cowWidth * cowScale / 2;
    }

    function homeY(index) {
        return index < columns ? st.ufoBackRowY : st.ufoFrontRowY;
    }

    function step() {
        if (abduct.running || finale.running)
            return;

        if (taken < stage) {
            targetX = homeX(taken) + cowWidth * cowScale / 2 - saucerWidth / 2;
            abduct.start();
        } else if (lost && saucerLift === 0) {
            finale.start();
        }
    }

    onStageChanged: {
        if (stage === 0) {
            abduct.stop();
            finale.stop();
            cheer.stop();
            flee.stop();
            taken = 0;
            beamOn = false;
            hop = 0;
            saucerLift = 0;
            saucerX = (width - saucerWidth) / 2;
        } else {
            step();
        }
    }

    onLostChanged: step()
    onWonChanged: {
        if (!won)
            return;

        cheer.start();
        if (stage > 0)
            flee.start();
    }

    SequentialAnimation {
        id: abduct

        NumberAnimation {
            target: rootHabloSceneUfo
            property: "saucerX"
            to: rootHabloSceneUfo.targetX
            duration: rootHabloSceneUfo.st.ufoFlyDuration
            easing.type: Easing.InOutCubic
        }

        ScriptAction {
            script: rootHabloSceneUfo.beamOn = true
        }

        PauseAnimation {
            duration: rootHabloSceneUfo.st.ufoBeamDelay
        }

        ScriptAction {
            script: rootHabloSceneUfo.taken++
        }

        PauseAnimation {
            duration: rootHabloSceneUfo.st.ufoRiseDuration
        }

        ScriptAction {
            script: {
                rootHabloSceneUfo.beamOn = false;
                Qt.callLater(rootHabloSceneUfo.step);
            }
        }
    }

    // Empty field, victory lap, gone.
    SequentialAnimation {
        id: finale

        NumberAnimation {
            target: rootHabloSceneUfo
            property: "saucerX"
            to: rootHabloSceneUfo.width - rootHabloSceneUfo.saucerWidth
            duration: rootHabloSceneUfo.st.ufoLapDuration
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            target: rootHabloSceneUfo
            property: "saucerX"
            to: 0
            duration: rootHabloSceneUfo.st.ufoLapDuration
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            target: rootHabloSceneUfo
            property: "saucerLift"
            to: -rootHabloSceneUfo.st.ufoLeaveDistance
            duration: rootHabloSceneUfo.st.ufoLeaveDuration
            easing.type: Easing.InCubic
        }
    }

    // You spelled it. The saucer leaves with whatever it managed to steal.
    NumberAnimation {
        id: flee

        target: rootHabloSceneUfo
        property: "saucerLift"
        to: -rootHabloSceneUfo.st.ufoLeaveDistance
        duration: rootHabloSceneUfo.st.ufoLeaveDuration
        easing.type: Easing.InCubic
    }

    SequentialAnimation {
        id: cheer

        loops: 3

        NumberAnimation {
            target: rootHabloSceneUfo
            property: "hop"
            to: -rootHabloSceneUfo.st.ufoHopHeight
            duration: rootHabloSceneUfo.st.ufoHopDuration
            easing.type: Easing.OutQuad
        }

        NumberAnimation {
            target: rootHabloSceneUfo
            property: "hop"
            to: 0
            duration: rootHabloSceneUfo.st.ufoHopDuration
            easing.type: Easing.InQuad
        }
    }

    SequentialAnimation on bob {
        loops: Animation.Infinite

        NumberAnimation {
            to: 2
            duration: 500
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            to: -2
            duration: 500
            easing.type: Easing.InOutSine
        }
    }

    Rectangle {
        x: 0
        y: rootHabloSceneUfo.st.ufoGroundY
        width: parent.width
        height: 2
        color: rootHabloSceneUfo.st.guideColor
    }

    Rectangle {
        x: rootHabloSceneUfo.saucerX + (rootHabloSceneUfo.saucerWidth - width) / 2
        y: rootHabloSceneUfo.saucerTop + rootHabloSceneUfo.saucerHeight
        width: rootHabloSceneUfo.st.ufoBeamWidth
        height: rootHabloSceneUfo.st.ufoGroundY - y
        opacity: rootHabloSceneUfo.beamOn ? 1 : 0

        gradient: Gradient {
            GradientStop {
                position: 0
                color: rootHabloSceneUfo.st.ufoBeamColor
            }

            GradientStop {
                position: 1
                color: "transparent"
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: rootHabloSceneUfo.st.ufoBeamFade
            }
        }
    }

    Repeater {
        model: rootHabloSceneUfo.total

        Item {
            id: cow

            required property int index
            readonly property bool gone: index < rootHabloSceneUfo.taken

            x: rootHabloSceneUfo.homeX(index)
            y: gone ? rootHabloSceneUfo.saucerTop + rootHabloSceneUfo.saucerHeight / 2 : rootHabloSceneUfo.homeY(index)
            width: rootHabloSceneUfo.cowWidth
            height: 14
            scale: (gone ? 0.5 : 1) * rootHabloSceneUfo.cowScale
            transformOrigin: Item.TopLeft
            opacity: gone ? 0 : 1
            transform: Translate {
                y: rootHabloSceneUfo.hop
            }

            // Off during a reset, so the herd is simply back for the next word.
            Behavior on y {
                enabled: rootHabloSceneUfo.stage > 0

                NumberAnimation {
                    duration: rootHabloSceneUfo.st.ufoRiseDuration
                    easing.type: Easing.InQuad
                }
            }

            Behavior on opacity {
                enabled: rootHabloSceneUfo.stage > 0

                SequentialAnimation {
                    PauseAnimation {
                        duration: rootHabloSceneUfo.st.ufoRiseDuration * 0.8
                    }

                    NumberAnimation {
                        duration: rootHabloSceneUfo.st.ufoRiseDuration * 0.2
                    }
                }
            }

            Behavior on scale {
                enabled: rootHabloSceneUfo.stage > 0

                NumberAnimation {
                    duration: rootHabloSceneUfo.st.ufoRiseDuration
                }
            }

            Rectangle {
                x: 0
                y: 0
                width: 7
                height: 7
                radius: 2
                color: rootHabloSceneUfo.st.cowColor
            }

            Rectangle {
                x: 4
                y: 2
                width: 17
                height: 8
                radius: 2
                color: rootHabloSceneUfo.st.cowColor
            }

            Rectangle {
                x: 10
                y: 3
                width: 6
                height: 4
                radius: 1
                color: rootHabloSceneUfo.st.cowPatchColor
            }

            Repeater {
                model: [6, 11, 17]

                Rectangle {
                    required property int modelData

                    x: modelData
                    y: 10
                    width: 2
                    height: 4
                    color: rootHabloSceneUfo.st.cowColor
                }
            }
        }
    }

    Item {
        x: rootHabloSceneUfo.saucerX
        y: rootHabloSceneUfo.stage > 0 ? rootHabloSceneUfo.saucerTop + rootHabloSceneUfo.saucerLift : -rootHabloSceneUfo.st.ufoLeaveDistance
        width: rootHabloSceneUfo.saucerWidth
        height: rootHabloSceneUfo.saucerHeight
        // A transform, so the hover does not keep restarting the fly-in.
        transform: Translate {
            y: rootHabloSceneUfo.bob
        }

        Behavior on y {
            enabled: rootHabloSceneUfo.saucerLift === 0 && !rootHabloSceneUfo.lost

            NumberAnimation {
                duration: rootHabloSceneUfo.st.ufoFlyDuration
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            width: 20
            height: 16
            radius: 10
            color: rootHabloSceneUfo.st.ufoDomeColor
        }

        Rectangle {
            x: 0
            y: 10
            width: parent.width
            height: 11
            radius: 5
            color: rootHabloSceneUfo.st.ufoColor
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 14
            spacing: 6

            Repeater {
                model: 4

                Rectangle {
                    width: 3
                    height: 3
                    radius: 2
                    color: rootHabloSceneUfo.st.ufoLightColor
                }
            }
        }
    }
}
