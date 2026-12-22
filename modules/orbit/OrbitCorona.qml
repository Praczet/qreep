import QtQuick

// The light around the sun in the middle: a soft glow that breathes.
Canvas {
    id: rootOrbitCorona

    required property QtObject ot
    property bool running: false
    property real breath: 1

    width: ot.centerSize * ot.coronaScale
    height: width
    scale: breath

    SequentialAnimation on breath {
        running: rootOrbitCorona.running
        loops: Animation.Infinite

        NumberAnimation {
            from: 0.94
            to: 1.06
            duration: rootOrbitCorona.ot.coronaSeconds * 500
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            from: 1.06
            to: 0.94
            duration: rootOrbitCorona.ot.coronaSeconds * 500
            easing.type: Easing.InOutSine
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        const r = width / 2;
        const c = ot.coronaColor;
        const glow = ctx.createRadialGradient(r, r, ot.centerSize * 0.4, r, r, r);

        ctx.reset();
        glow.addColorStop(0, c);
        glow.addColorStop(0.4, Qt.rgba(c.r, c.g, c.b, c.a * 0.35));
        glow.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0));
        ctx.fillStyle = glow;
        ctx.fillRect(0, 0, width, height);
    }
}
