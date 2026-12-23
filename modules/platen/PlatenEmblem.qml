import QtQuick

// A project's stamp in the coloured ink, drawn on a 200 x 200 field.
// clock | seal | balloon | tiles
Canvas {
    id: rootPlatenEmblem

    required property string kind

    onKindChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const c = getContext("2d");
        const draw = ({ clock: clock, seal: seal, balloon: balloon, tiles: tiles })[kind];

        c.reset();
        if (!draw)
            return;
        c.scale(width / 200, height / 200);
        c.lineCap = "butt";
        draw(c);
    }

    function ink(c, alpha) {
        c.fillStyle = c.strokeStyle = Qt.rgba(0, 0, 0, alpha);
    }

    function disc(c, x, y, radius) {
        c.beginPath();
        c.arc(x, y, radius, 0, 2 * Math.PI);
        c.fill();
    }

    function ring(c, radius, thickness) {
        c.lineWidth = thickness;
        c.beginPath();
        c.arc(100, 100, radius, 0, 2 * Math.PI);
        c.stroke();
    }

    function line(c, x1, y1, x2, y2, thickness) {
        c.lineWidth = thickness;
        c.beginPath();
        c.moveTo(x1, y1);
        c.lineTo(x2, y2);
        c.stroke();
    }

    function box(c, x, y, w, h, r) {
        c.beginPath();
        c.moveTo(x + r, y);
        c.arcTo(x + w, y, x + w, y + h, r);
        c.arcTo(x + w, y + h, x, y + h, r);
        c.arcTo(x, y + h, x, y, r);
        c.arcTo(x, y, x + w, y, r);
        c.closePath();
        c.fill();
    }

    function clock(c) {
        ink(c, 0.32);
        disc(c, 100, 100, 88);
        ink(c, 1);
        ring(c, 90, 12);
        for (let hour = 0; hour < 12; hour++) {
            const angle = hour * Math.PI / 6;
            const inner = hour % 3 === 0 ? 58 : 68;

            line(c, 100 + inner * Math.sin(angle), 100 - inner * Math.cos(angle), 100 + 77 * Math.sin(angle), 100 - 77 * Math.cos(angle), hour % 3 === 0 ? 11 : 6);
        }
        // Ten past ten, as in every shop window.
        line(c, 100, 100, 66, 80, 13);
        line(c, 100, 100, 152, 70, 9);
        disc(c, 100, 100, 12);
    }

    function seal(c) {
        ink(c, 0.32);
        disc(c, 100, 100, 74);
        ink(c, 1);
        ring(c, 92, 9);
        ring(c, 76, 4);
        // One line through seven points.
        c.lineWidth = 7;
        c.lineJoin = "miter";
        c.beginPath();
        for (let i = 0; i < 7; i++) {
            const angle = i * 3 * 2 * Math.PI / 7;

            c.lineTo(100 + 72 * Math.sin(angle), 100 - 72 * Math.cos(angle));
        }
        c.closePath();
        c.stroke();
        disc(c, 100, 100, 11);
    }

    // The "lu" of the LUCID logo.
    function balloon(c) {
        ink(c, 1);
        disc(c, 104, 94, 88);
        c.beginPath();
        c.moveTo(36, 142);
        c.quadraticCurveTo(38, 172, 12, 196);
        c.quadraticCurveTo(58, 194, 82, 172);
        c.closePath();
        c.fill();
        c.globalCompositeOperation = "destination-out";
        box(c, 54, 26, 26, 140, 12);
        box(c, 94, 60, 26, 106, 12);
        box(c, 126, 60, 26, 106, 12);
        c.fillRect(106, 146, 34, 20);
        c.fillRect(140, 150, 12, 16);
        c.globalCompositeOperation = "source-over";
        c.fillRect(120, 60, 6, 88);
    }

    // The Qreep icon.
    function tiles(c) {
        ink(c, 0.55);
        box(c, 6, 6, 92, 92, 20);
        ink(c, 0.25);
        box(c, 106, 30, 66, 68, 16);
        ink(c, 0.75);
        box(c, 14, 106, 76, 76, 16);
        ink(c, 1);
        box(c, 98, 106, 86, 86, 18);
        c.globalCompositeOperation = "destination-out";
        c.save();
        c.translate(94, 96);
        c.scale(1, 1.08);
        c.lineWidth = 27;
        c.beginPath();
        c.arc(0, 0, 39, 0, 2 * Math.PI);
        c.stroke();
        c.restore();
        c.beginPath();
        c.moveTo(96, 140);
        c.lineTo(122, 134);
        c.lineTo(148, 170);
        c.lineTo(122, 170);
        c.closePath();
        c.fill();
        c.globalCompositeOperation = "source-over";
    }
}
