import QtQuick

// The original: stage 1-3 build the gallows, 4-10 rope, head, body, arms, legs.
Item {
    id: rootHabloSceneGallows

    required property QtObject st
    required property int stage
    required property int total
    required property bool lost
    required property bool won

    property real swing: 0

    onStageChanged: {
        gallowsCanvas.requestPaint();
        figureCanvas.requestPaint();
    }

    onLostChanged: {
        figureCanvas.requestPaint();
        if (!lost)
            swing = 0;
    }

    // Pieces are fixed drawings, so other life counts map onto the same ten.
    readonly property int piece: Math.round(stage * 10 / Math.max(1, total))

    function line(context, fromX, fromY, toX, toY) {
        context.beginPath();
        context.moveTo(fromX, fromY);
        context.lineTo(toX, toY);
        context.stroke();
    }

    // The rope is what the swing hangs from, so the whole figure turns around it.
    SequentialAnimation on swing {
        running: rootHabloSceneGallows.lost
        loops: Animation.Infinite

        NumberAnimation {
            to: rootHabloSceneGallows.st.swingAngle
            duration: rootHabloSceneGallows.st.swingDuration
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            to: -rootHabloSceneGallows.st.swingAngle
            duration: rootHabloSceneGallows.st.swingDuration
            easing.type: Easing.InOutSine
        }
    }

    Item {
        anchors.centerIn: parent
        width: rootHabloSceneGallows.st.gallowsWidth
        height: rootHabloSceneGallows.st.sceneHeight

        Canvas {
            id: gallowsCanvas

            anchors.fill: parent
            onPaint: {
                const context = getContext("2d");
                const piece = rootHabloSceneGallows.piece;

                context.clearRect(0, 0, width, height);
                context.lineWidth = rootHabloSceneGallows.st.gallowsLineWidth;
                context.lineCap = "round";
                context.strokeStyle = rootHabloSceneGallows.st.secondaryTextColor;

                if (piece >= 1)
                    rootHabloSceneGallows.line(context, 8, 124, 72, 124);
                if (piece >= 2)
                    rootHabloSceneGallows.line(context, 22, 124, 22, 8);
                if (piece >= 3) {
                    rootHabloSceneGallows.line(context, 22, 8, 78, 8);
                    rootHabloSceneGallows.line(context, 22, 30, 44, 8);
                }
            }
        }

        Canvas {
            id: figureCanvas

            anchors.fill: parent
            transform: Rotation {
                origin.x: 78
                origin.y: 8
                angle: rootHabloSceneGallows.swing
            }
            onPaint: {
                const context = getContext("2d");
                const piece = rootHabloSceneGallows.piece;

                context.clearRect(0, 0, width, height);
                context.lineWidth = rootHabloSceneGallows.st.gallowsLineWidth;
                context.lineCap = "round";
                context.strokeStyle = rootHabloSceneGallows.lost ? rootHabloSceneGallows.st.wrongColor : rootHabloSceneGallows.st.primaryTextColor;

                if (piece >= 4)
                    rootHabloSceneGallows.line(context, 78, 8, 78, 26);
                if (piece >= 5) {
                    context.beginPath();
                    context.arc(78, 38, 12, 0, Math.PI * 2);
                    context.stroke();
                }
                if (piece >= 6)
                    rootHabloSceneGallows.line(context, 78, 50, 78, 88);
                if (piece >= 7)
                    rootHabloSceneGallows.line(context, 78, 58, 60, 74);
                if (piece >= 8)
                    rootHabloSceneGallows.line(context, 78, 58, 96, 74);
                if (piece >= 9)
                    rootHabloSceneGallows.line(context, 78, 88, 62, 112);
                if (piece >= 10)
                    rootHabloSceneGallows.line(context, 78, 88, 94, 112);

                // X eyes. Subtlety was not requested.
                if (rootHabloSceneGallows.lost) {
                    context.lineWidth = rootHabloSceneGallows.st.gallowsEyeLineWidth;
                    rootHabloSceneGallows.line(context, 70, 33, 75, 38);
                    rootHabloSceneGallows.line(context, 75, 33, 70, 38);
                    rootHabloSceneGallows.line(context, 81, 33, 86, 38);
                    rootHabloSceneGallows.line(context, 86, 33, 81, 38);
                }
            }
        }
    }
}
