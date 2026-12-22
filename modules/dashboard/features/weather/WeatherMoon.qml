import QtQuick

// One moon in its phase: the dark disc, and the lit part on the right while it
// waxes, on the left while it wanes. No Quickshell imports.
Canvas {
    id: rootWeatherMoon

    required property QtObject wt
    // 0..1 of the disc lit, and whether it is growing.
    property real fraction: 1
    property bool waxing: true

    width: 16
    height: 16

    onFractionChanged: requestPaint()
    onWaxingChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        const r = Math.min(width, height) / 2 - 0.5;
        const f = fraction;

        ctx.reset();
        ctx.translate(width / 2, height / 2);

        ctx.fillStyle = wt.moonDarkColor;
        ctx.beginPath();
        ctx.arc(0, 0, r, 0, 2 * Math.PI);
        ctx.fill();

        ctx.fillStyle = wt.moonColor;
        ctx.beginPath();
        ctx.moveTo(0, -r);
        ctx.arc(0, 0, r, -Math.PI / 2, Math.PI / 2, !waxing);
        // The terminator, half an ellipse back to the top: into the lit side while a
        // crescent, out into the dark side once past half.
        ctx.scale(Math.max(0.01, Math.abs(1 - 2 * f)), 1);
        if ((f < 0.5) === waxing)
            ctx.arc(0, 0, r, Math.PI / 2, -Math.PI / 2, true);
        else
            ctx.arc(0, 0, r, Math.PI / 2, 3 * Math.PI / 2, false);
        ctx.fill();
    }
}
