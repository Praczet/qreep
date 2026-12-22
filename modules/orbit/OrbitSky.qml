import QtQuick

// Behind Orbit: two soft clouds of colour drifting very slowly, and stars. The stars
// are painted once, in three layers; each layer breathes on its own beat, so the sky
// twinkles without repainting anything. Nothing here moves while Orbit is closed.
Item {
    id: rootOrbitSky

    required property QtObject ot
    property bool running: false

    // Two soft clouds, one in each accent, slowly circling the middle.
    Repeater {
        model: [
            { tone: rootOrbitSky.ot.nebulaColor, size: 1.1, dx: -0.16, dy: -0.08, phase: 0 },
            { tone: rootOrbitSky.ot.nebulaSecondColor, size: 0.9, dx: 0.18, dy: 0.12, phase: 0.5 }
        ]

        Canvas {
            id: cloud

            required property var modelData

            property real turn: modelData.phase

            readonly property real side: Math.min(rootOrbitSky.width, rootOrbitSky.height) * modelData.size

            width: side
            height: side
            x: rootOrbitSky.width / 2 - side / 2 + rootOrbitSky.width * (modelData.dx + 0.03 * Math.cos(turn * 2 * Math.PI))
            y: rootOrbitSky.height / 2 - side / 2 + rootOrbitSky.height * (modelData.dy + 0.04 * Math.sin(turn * 2 * Math.PI))

            NumberAnimation on turn {
                from: cloud.modelData.phase
                to: cloud.modelData.phase + 1
                duration: rootOrbitSky.ot.nebulaSeconds * 1000
                loops: Animation.Infinite
                running: rootOrbitSky.running
            }

            onPaint: {
                const ctx = getContext("2d");
                const r = width / 2;
                const glow = ctx.createRadialGradient(r, r, 0, r, r, r);
                const c = modelData.tone;

                ctx.reset();
                glow.addColorStop(0, c);
                glow.addColorStop(0.55, Qt.rgba(c.r, c.g, c.b, c.a * 0.45));
                glow.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0));
                ctx.fillStyle = glow;
                ctx.fillRect(0, 0, width, height);
            }
        }
    }

    Repeater {
        model: 3

        Canvas {
            id: stars

            required property int index

            anchors.fill: parent
            opacity: 0.5

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            SequentialAnimation on opacity {
                running: rootOrbitSky.running
                loops: Animation.Infinite

                PauseAnimation {
                    duration: stars.index * rootOrbitSky.ot.twinkleSeconds * 330
                }

                NumberAnimation {
                    from: 0.25
                    to: 1
                    duration: rootOrbitSky.ot.twinkleSeconds * 500
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    from: 1
                    to: 0.25
                    duration: rootOrbitSky.ot.twinkleSeconds * 500
                    easing.type: Easing.InOutSine
                }
            }

            onPaint: {
                const ctx = getContext("2d");
                const c = rootOrbitSky.ot.starColor;
                // The same sky every time: a small seeded generator, one seed per layer.
                let seed = 9301 + index * 49297;
                const next = () => {
                    seed = (seed * 16807) % 2147483647;
                    return seed / 2147483647;
                };

                ctx.reset();
                for (let i = 0; i < rootOrbitSky.ot.starCount / 3; i++) {
                    const x = next() * width;
                    const y = next() * height;
                    const big = next();
                    const r = big > 0.97 ? 2.1 : big > 0.85 ? 1.4 : 0.85;

                    ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.4 + next() * 0.6);
                    ctx.beginPath();
                    ctx.arc(x, y, r, 0, 2 * Math.PI);
                    ctx.fill();
                }
            }
        }
    }
}
