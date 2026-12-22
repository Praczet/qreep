import QtQuick

// Light from the sun to the selected planet, like a rope. When the selection moves,
// the end at the sun turns to the new planet almost at once while the tip is still
// dragging behind from the old one, so the beam bends; then the tip swings over,
// overshoots and settles, and the beam is straight again. It follows the planet as
// it floats and turns.
//
// Two springs, stepped every frame: a stiff one for the base and a loose one for the
// tip. (SpringAnimation restarts whenever its target moves, and a floating planet
// moves every frame, so it never got going.)
Canvas {
    id: rootOrbitBeam

    required property QtObject ot
    // The selected planet, or null.
    property Item target: null
    required property real originX
    required property real originY
    // How far from the middle the beam can reach; sizes the canvas.
    property real reach: 0

    readonly property real tx: target ? target.x + target.width / 2 - originX : 0
    readonly property real ty: target ? target.y + target.height / 2 - originY : 0
    readonly property real startAt: ot.centerSize / 2
    readonly property real aimAngle: Math.atan2(ty, tx) * 180 / Math.PI
    readonly property real aimLength: Math.max(0, Math.sqrt(tx * tx + ty * ty) - startAt - (target ? target.scale * ot.centerSize / 2 : 0))

    // Degrees, and how fast each is turning.
    property real baseAngle: 0
    property real baseSpeed: 0
    property real tipAngle: 0
    property real tipSpeed: 0
    property real length: 0
    property real lengthSpeed: 0

    width: reach * 2
    height: width
    x: originX - width / 2
    y: originY - height / 2
    opacity: target ? target.opacity : 0
    visible: target !== null && length > 1

    Behavior on opacity {
        NumberAnimation {
            duration: rootOrbitBeam.ot.selectDuration
        }
    }

    // The first planet is pointed at, not swung to.
    onTargetChanged: {
        if (target && length <= 1) {
            baseAngle = aimAngle;
            tipAngle = aimAngle;
            baseSpeed = 0;
            tipSpeed = 0;
        }
    }

    FrameAnimation {
        running: rootOrbitBeam.target !== null
        onTriggered: {
            rootOrbitBeam.step(Math.min(0.05, frameTime));
            rootOrbitBeam.requestPaint();
        }
    }

    // Always the short way round, so going from the last planet to the first does not
    // swing across the whole ring.
    function towards(from, to) {
        let turn = (to - from) % 360;
        if (turn > 180)
            turn -= 360;
        if (turn < -180)
            turn += 360;
        return turn;
    }

    function step(dt) {
        baseSpeed += (ot.beamBaseStiffness * towards(baseAngle, aimAngle) - ot.beamBaseFriction * baseSpeed) * dt;
        baseAngle += baseSpeed * dt;
        tipSpeed += (ot.beamStiffness * towards(tipAngle, aimAngle) - ot.beamFriction * tipSpeed) * dt;
        tipAngle += tipSpeed * dt;
        lengthSpeed += (ot.beamStiffness * (aimLength - length) - ot.beamFriction * lengthSpeed) * dt;
        length = Math.max(0, length + lengthSpeed * dt);
    }

    onPaint: {
        const ctx = getContext("2d");
        const c = width / 2;
        const base = baseAngle * Math.PI / 180;
        const tip = tipAngle * Math.PI / 180;
        const sx = c + Math.cos(base) * startAt;
        const sy = c + Math.sin(base) * startAt;
        const ex = c + Math.cos(tip) * (startAt + length);
        const ey = c + Math.sin(tip) * (startAt + length);
        // Leaves the sun the way the base points, then bends round to the tip.
        const bend = startAt + length * ot.beamBend;
        const cx = c + Math.cos(base) * bend;
        const cy = c + Math.sin(base) * bend;
        const color = ot.beamColor;

        ctx.reset();
        if (length <= 1)
            return;

        const fade = ctx.createLinearGradient(sx, sy, ex, ey);
        fade.addColorStop(0, color);
        fade.addColorStop(1, Qt.rgba(color.r, color.g, color.b, 0.05));
        const glow = ctx.createLinearGradient(sx, sy, ex, ey);
        glow.addColorStop(0, Qt.rgba(color.r, color.g, color.b, color.a * 0.3));
        glow.addColorStop(1, Qt.rgba(color.r, color.g, color.b, 0));

        ctx.lineCap = "round";
        ctx.beginPath();
        ctx.moveTo(sx, sy);
        ctx.quadraticCurveTo(cx, cy, ex, ey);

        ctx.strokeStyle = glow;
        ctx.lineWidth = ot.beamWidth * 3;
        ctx.stroke();

        ctx.strokeStyle = fade;
        ctx.lineWidth = ot.beamWidth;
        ctx.stroke();
    }
}
