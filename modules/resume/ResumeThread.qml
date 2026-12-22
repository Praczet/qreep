import QtQuick

// The thread through the project cards' dots, newest on the left: a soft line that
// bows up and down between them, runs in from the left (now) and trails away to the
// right (longer ago). It sways slowly. No Quickshell imports.
Canvas {
    id: rootResumeThread

    required property QtObject rt
    // Dot centres, in this canvas's coordinates, newest first.
    property var points: []
    property bool running: false
    property real sway: 0

    NumberAnimation on sway {
        from: 0
        to: 2 * Math.PI
        duration: 9000
        loops: Animation.Infinite
        running: rootResumeThread.running
    }

    onSwayChanged: requestPaint()
    onPointsChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        const list = points;
        const c = rt.threadColor;

        ctx.reset();
        if (list.length === 0)
            return;

        const first = list[0];
        const last = list[list.length - 1];
        const lead = { x: first.x - rt.threadTail, y: first.y + 18 * Math.sin(sway) };
        const tail = { x: last.x + rt.threadTail, y: last.y - 18 * Math.sin(sway + 1) };
        const all = [lead].concat(list, [tail]);
        const fade = ctx.createLinearGradient(lead.x, 0, tail.x, 0);

        fade.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0));
        fade.addColorStop(0.12, c);
        fade.addColorStop(0.7, c);
        fade.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0));

        ctx.strokeStyle = fade;
        ctx.lineWidth = 1.5;
        ctx.lineCap = "round";
        ctx.beginPath();
        ctx.moveTo(all[0].x, all[0].y);
        for (let i = 1; i < all.length; i++) {
            const a = all[i - 1];
            const b = all[i];
            // Each stretch bows the other way, a little more or less as it sways.
            const bow = (i % 2 === 0 ? 1 : -1) * (26 + 8 * Math.sin(sway + i));
            const mx = (a.x + b.x) / 2;

            ctx.bezierCurveTo(mx, a.y + bow, mx, b.y + bow, b.x, b.y);
        }
        ctx.stroke();
    }
}
