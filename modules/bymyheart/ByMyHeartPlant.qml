import QtQuick

// All the progress there is: a seed, a sprout with one leaf, two leaves, and a closed
// tulip once you say you know the text. A slim stem and hairline outlines on a 40 x 56 field.
// It is a quiet mark, not a reward: nothing bounces, shines or counts.
Item {
    id: rootByMyHeartPlant

    property int opened: 0
    property bool learned: false
    property color tone: "white"
    // 0..1, for growing in together with a page.
    property real reveal: 1

    property real stem: learned || opened > 1 ? 1 : opened > 0 ? 0.74 : 0
    property real firstLeaf: learned || opened > 0 ? 1 : 0
    property real secondLeaf: learned || opened > 1 ? 1 : 0
    property real flower: learned ? 1 : 0

    implicitWidth: 40
    implicitHeight: 56

    onStemChanged: canvas.requestPaint()
    onFirstLeafChanged: canvas.requestPaint()
    onSecondLeafChanged: canvas.requestPaint()
    onFlowerChanged: canvas.requestPaint()
    onRevealChanged: canvas.requestPaint()
    onToneChanged: canvas.requestPaint()

    Behavior on stem {
        NumberAnimation {
            duration: 1400
            easing.type: Easing.InOutSine
        }
    }

    Behavior on firstLeaf {
        Sprouting {
            wait: 350
        }
    }

    Behavior on secondLeaf {
        Sprouting {
            wait: 500
        }
    }

    Behavior on flower {
        Sprouting {
            wait: 300
        }
    }

    component Sprouting: SequentialAnimation {
        property int wait: 0

        PauseAnimation {
            duration: wait
        }

        NumberAnimation {
            duration: 1400
            easing.type: Easing.InOutSine
        }
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const context = getContext("2d");
            const plant = rootByMyHeartPlant;
            // While a page arrives, the stem comes first and the rest follows it.
            const part = start => Math.max(0, Math.min(1, (plant.reveal - start) / 0.5));

            context.reset();
            context.scale(width / 40, height / 56);
            context.strokeStyle = plant.tone;
            context.lineCap = "round";
            context.lineJoin = "round";
            context.lineWidth = 0.8;
            context.fillStyle = plant.tone;

            const height01 = plant.stem * part(0);
            if (height01 < 0.02) {
                // A seed, waiting.
                context.globalAlpha = 0.7 * part(0);
                context.beginPath();
                context.ellipse(17.8, 51, 4.4, 3);
                context.stroke();
                return;
            }

            // It gives the tulip some room above.
            const top = height01 * (1 - 0.1 * plant.flower * part(0.5));

            // Wide at the ground, a point at the top: up one edge and down the other.
            context.beginPath();
            for (let step = 0; step <= 48; step += 1) {
                const point = edge(step <= 24 ? step / 24 : (48 - step) / 24, top, step <= 24 ? -1 : 1);
                if (step === 0)
                    context.moveTo(point.x, point.y);
                else
                    context.lineTo(point.x, point.y);
            }
            context.closePath();
            context.fill();

            leaf(context, edge(0.26, top, -1), -0.95, 14, plant.firstLeaf * part(0.25));
            leaf(context, edge(0.56, top, 1), 1.2, 14, plant.secondLeaf * part(0.35));
            tulip(context, top, plant.flower * part(0.5));
        }

        // The stem: a lazy S from the ground up, 0..1.
        function along(t) {
            const mix = (a, b, c, d) => a * Math.pow(1 - t, 3) + 3 * b * t * Math.pow(1 - t, 2) + 3 * c * t * t * (1 - t) + d * t * t * t;

            return Qt.point(mix(21, 1, 39, 18), mix(54, 43, 30, 13));
        }

        // A point on the left (-1) or right (1) edge of a stem that ends at `top`.
        function edge(part, top, side) {
            const here = along(part * top);

            // Sideways, so the foot stands flat on the ground.
            return Qt.point(here.x + (0.2 + 1.1 * (1 - part)) * side, here.y);
        }

        // A leaf that bends down a little at the tip. `lean` is radians from upright.
        function leaf(context, from, lean, length, grown) {
            if (grown <= 0.01)
                return;
            const side = Math.sign(lean);

            context.save();
            context.translate(from.x, from.y);
            context.rotate(lean);
            context.scale(grown, grown);
            context.lineWidth /= Math.max(0.2, grown);
            context.beginPath();
            context.moveTo(0, 0);
            context.bezierCurveTo(-6 * side, -length * 0.35, -5 * side, -length * 0.85, 2.5 * side, -length);
            context.bezierCurveTo(5 * side, -length * 0.6, 4.5 * side, -length * 0.25, 0, 0);
            context.stroke();
            context.restore();
        }

        // A closed tulip on the tip of the stem, leaning the way the stem leans.
        function tulip(context, top, grown) {
            if (grown <= 0.01)
                return;
            const tip = along(top);
            const below = along(top - 0.02);

            context.save();
            context.translate(tip.x, tip.y);
            context.rotate(Math.atan2(tip.x - below.x, below.y - tip.y));
            context.scale(grown, grown);
            context.lineWidth /= Math.max(0.2, grown);
            // Still shut: one petal in front, and the tips of two more held close behind it.
            context.beginPath();
            context.moveTo(0, 0);
            context.bezierCurveTo(-5, -2.4, -4.2, -8.5, 0, -13.5);
            context.bezierCurveTo(4.2, -8.5, 5, -2.4, 0, 0);
            for (const side of [-1, 1]) {
                context.moveTo(0, 0);
                context.bezierCurveTo(6.8 * side, -0.6, 5.8 * side, -8, 2.5 * side, -12.9);
                context.lineTo(1.65 * side, -11.3);
            }
            context.stroke();
            context.restore();
        }
    }
}
