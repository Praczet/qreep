import QtQuick

// A ship corridor, a locked door, and an egg nobody ordered. Each miss is a wrong
// code: one more red light above the door, one more crack in the egg. On the last
// one it hatches and the tenant introduces itself. Spell the word and he leaves.
Item {
    id: rootHabloSceneDoor

    required property QtObject st
    required property int stage
    required property int total
    required property bool lost
    required property bool won

    // Trails stage so the crack grows instead of appearing.
    property real lit: stage
    property real jab: 0
    property real buzz: 0
    property real wobble: 0
    property real hatch: 0
    property real rise: 0
    property real leap: 0
    property real knock: 0
    property real munch: 0
    property real doorOpen: 0
    property real walk: 0

    readonly property int floorY: 122
    readonly property int ceilingY: 12
    readonly property int eggX: 24
    readonly property int manX: 70
    readonly property int doorLeft: 106
    readonly property int doorRight: 140
    readonly property int doorTop: 58
    readonly property int keypadLeft: 86
    readonly property int keypadTop: 80
    readonly property int keypadWidth: 14
    readonly property int keypadHeight: 18
    readonly property var crackPoints: [[-14, -16], [-9, -20], [-4, -13], [1, -20], [6, -13], [14, -18]]
    readonly property bool worried: !won && stage >= total - 3
    readonly property real wobbleSize: st.doorEggWobble * (0.4 + 0.6 * stage / Math.max(1, total))

    clip: true

    onLitChanged: canvas.requestPaint()
    onJabChanged: canvas.requestPaint()
    onBuzzChanged: canvas.requestPaint()
    onWobbleChanged: canvas.requestPaint()
    onHatchChanged: canvas.requestPaint()
    onRiseChanged: canvas.requestPaint()
    onLeapChanged: canvas.requestPaint()
    onKnockChanged: canvas.requestPaint()
    onMunchChanged: canvas.requestPaint()
    onDoorOpenChanged: canvas.requestPaint()
    onWalkChanged: canvas.requestPaint()

    onStageChanged: {
        if (stage === 0)
            reset();
        else
            press.restart();
    }

    onLostChanged: {
        if (lost)
            attack.start();
    }

    // A clean word changes no stage, so the end of a win has to reset too.
    onWonChanged: {
        if (won)
            getAway.start();
        else
            reset();
    }

    function reset() {
        press.stop();
        attack.stop();
        getAway.stop();
        jab = 0;
        buzz = 0;
        wobble = 0;
        hatch = 0;
        rise = 0;
        leap = 0;
        knock = 0;
        munch = 0;
        doorOpen = 0;
        walk = 0;
        canvas.requestPaint();
    }

    Behavior on lit {
        enabled: rootHabloSceneDoor.stage > 0

        NumberAnimation {
            duration: rootHabloSceneDoor.st.doorPressDuration * 2
            easing.type: Easing.OutCubic
        }
    }

    // One wrong code: poke the keypad, keypad objects, egg takes an interest.
    ParallelAnimation {
        id: press

        SequentialAnimation {
            NumberAnimation {
                target: rootHabloSceneDoor
                property: "jab"
                to: 1
                duration: rootHabloSceneDoor.st.doorPressDuration
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: rootHabloSceneDoor
                property: "jab"
                to: 0
                duration: rootHabloSceneDoor.st.doorPressDuration
                easing.type: Easing.InQuad
            }
        }

        SequentialAnimation {
            PauseAnimation {
                duration: rootHabloSceneDoor.st.doorPressDuration
            }

            PropertyAction {
                target: rootHabloSceneDoor
                property: "buzz"
                value: 1
            }

            NumberAnimation {
                target: rootHabloSceneDoor
                property: "buzz"
                to: 0
                duration: rootHabloSceneDoor.st.doorBuzzDuration
            }
        }

        SequentialAnimation {
            NumberAnimation {
                target: rootHabloSceneDoor
                property: "wobble"
                to: rootHabloSceneDoor.wobbleSize
                duration: rootHabloSceneDoor.st.doorWobbleDuration
            }

            NumberAnimation {
                target: rootHabloSceneDoor
                property: "wobble"
                to: -rootHabloSceneDoor.wobbleSize
                duration: rootHabloSceneDoor.st.doorWobbleDuration * 2
            }

            NumberAnimation {
                target: rootHabloSceneDoor
                property: "wobble"
                to: 0
                duration: rootHabloSceneDoor.st.doorWobbleDuration
            }
        }
    }

    // Out of codes: hatch, have a look at him, jump, lunch.
    SequentialAnimation {
        id: attack

        PauseAnimation {
            duration: rootHabloSceneDoor.st.doorPressDuration * 2
        }

        ParallelAnimation {
            NumberAnimation {
                target: rootHabloSceneDoor
                property: "hatch"
                to: 1
                duration: rootHabloSceneDoor.st.doorHatchDuration
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: rootHabloSceneDoor
                property: "rise"
                to: 1
                duration: rootHabloSceneDoor.st.doorHatchDuration
                easing.type: Easing.OutBack
            }
        }

        PauseAnimation {
            duration: rootHabloSceneDoor.st.doorStareDuration
        }

        NumberAnimation {
            target: rootHabloSceneDoor
            property: "leap"
            to: 1
            duration: rootHabloSceneDoor.st.doorLeapDuration
            easing.type: Easing.InOutQuad
        }

        NumberAnimation {
            target: rootHabloSceneDoor
            property: "knock"
            to: 1
            duration: rootHabloSceneDoor.st.doorKnockDuration
            easing.type: Easing.OutBounce
        }

        SequentialAnimation {
            loops: rootHabloSceneDoor.st.doorMunchCount

            NumberAnimation {
                target: rootHabloSceneDoor
                property: "munch"
                to: 1
                duration: rootHabloSceneDoor.st.doorMunchDuration
            }

            NumberAnimation {
                target: rootHabloSceneDoor
                property: "munch"
                to: 0
                duration: rootHabloSceneDoor.st.doorMunchDuration
            }
        }
    }

    // Right code at last. The door shuts behind him, because he is not stupid.
    SequentialAnimation {
        id: getAway

        NumberAnimation {
            target: rootHabloSceneDoor
            property: "doorOpen"
            to: 1
            duration: rootHabloSceneDoor.st.doorSlideDuration
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: rootHabloSceneDoor
            property: "walk"
            to: 1
            duration: rootHabloSceneDoor.st.doorWalkDuration
        }

        NumberAnimation {
            target: rootHabloSceneDoor
            property: "doorOpen"
            to: 0
            duration: rootHabloSceneDoor.st.doorSlideDuration
            easing.type: Easing.InOutCubic
        }
    }

    function line(context, fromX, fromY, toX, toY) {
        context.beginPath();
        context.moveTo(fromX, fromY);
        context.lineTo(toX, toY);
        context.stroke();
    }

    function disc(context, x, y, radius) {
        context.beginPath();
        context.arc(x, y, radius, 0, Math.PI * 2);
        context.fill();
    }

    function box(context, x, y, boxWidth, boxHeight) {
        context.beginPath();
        context.rect(x, y, boxWidth, boxHeight);
        context.fill();
        context.stroke();
    }

    function paintCorridor(context) {
        context.lineWidth = 2;
        context.strokeStyle = st.guideColor;
        line(context, 0, ceilingY, width, ceilingY);
        line(context, 0, floorY, width, floorY);

        context.lineWidth = 1;
        context.globalAlpha = 0.35;
        for (const seam of [8, 62, 100])
            line(context, seam, ceilingY, seam, floorY);
        context.globalAlpha = 1;

        // Space, helpfully on the other side of the wall.
        context.fillStyle = st.cowPatchColor;
        context.strokeStyle = st.borderColor;
        context.lineWidth = 2;
        context.beginPath();
        context.arc(35, 38, 12, 0, Math.PI * 2);
        context.fill();
        context.stroke();
        context.fillStyle = st.guideColor;
        disc(context, 30, 33, 0.8);
        disc(context, 39, 36, 0.8);
        disc(context, 34, 44, 0.8);
    }

    function paintDoorway(context) {
        context.strokeStyle = st.borderColor;
        context.fillStyle = st.cowPatchColor;
        context.lineWidth = 2;
        box(context, doorLeft, doorTop, doorRight - doorLeft, floorY - doorTop);
    }

    function paintDoorPanel(context) {
        const panelHeight = floorY - doorTop;

        context.save();
        context.beginPath();
        context.rect(doorLeft, doorTop, doorRight - doorLeft, panelHeight);
        context.clip();
        context.translate(0, -doorOpen * panelHeight);

        context.fillStyle = st.stationColor;
        context.strokeStyle = st.borderColor;
        context.lineWidth = 1;
        box(context, doorLeft, doorTop, doorRight - doorLeft, panelHeight);
        context.fillStyle = st.cowPatchColor;
        box(context, doorLeft + 11, doorTop + 9, 12, 9);
        context.fillStyle = st.rayColor;
        context.fillRect(doorLeft + 1, doorTop + 34, doorRight - doorLeft - 2, 3);

        context.restore();
    }

    function paintKeypad(context) {
        context.fillStyle = st.stationColor;
        context.strokeStyle = st.borderColor;
        context.lineWidth = 1;
        box(context, keypadLeft, keypadTop, keypadWidth, keypadHeight);

        context.fillStyle = won ? st.correctColor : st.borderColor;
        context.fillRect(keypadLeft + 2, keypadTop + 2, keypadWidth - 4, 3);
        if (buzz > 0) {
            context.globalAlpha = buzz;
            context.fillStyle = st.wrongColor;
            context.fillRect(keypadLeft + 2, keypadTop + 2, keypadWidth - 4, 3);
            context.globalAlpha = 1;
        }

        context.fillStyle = st.guideColor;
        for (let row = 0; row < 3; row++) {
            for (let column = 0; column < 3; column++)
                disc(context, keypadLeft + 3.5 + column * 3.5, keypadTop + 8 + row * 3.7, 0.9);
        }
    }

    // Spread over a fixed strip, so any number of lives fits.
    function paintLights(context) {
        const spacing = (doorRight - keypadLeft) / Math.max(1, total);
        const radius = Math.min(1.8, spacing * 0.36);

        for (let index = 0; index < total; index++) {
            const x = keypadLeft + spacing * (index + 0.5);
            const progress = Math.max(0, Math.min(1, lit - index));

            context.fillStyle = st.borderColor;
            disc(context, x, doorTop - 9, radius);

            if (progress > 0) {
                context.globalAlpha = progress;
                context.fillStyle = st.wrongColor;
                disc(context, x, doorTop - 9, radius);
                context.globalAlpha = 1;
            }
        }
    }

    function paintMan(context) {
        const stride = Math.sin(walk * Math.PI * 8) * 5 + munch * 2;
        const handX = 6 + 12 * jab;
        const handY = -19 - 11 * jab;

        context.save();
        context.translate(manX + (doorLeft + 16 - manX) * walk, floorY - 1);
        context.rotate(knock * Math.PI / 2);

        context.strokeStyle = st.primaryTextColor;
        context.lineWidth = 2;
        line(context, 0, -16, -5 + stride, 0);
        line(context, 0, -16, 5 - stride, 0);
        line(context, 0, -16, 0, -32);
        line(context, 0, -30, handX, handY);
        if (worried)
            line(context, 0, -30, -9, -38);
        else
            line(context, 0, -30, -6, -19);

        context.fillStyle = st.cowPatchColor;
        context.beginPath();
        context.arc(0, -38, 6, 0, Math.PI * 2);
        context.fill();
        context.stroke();

        if (knock > 0.5) {
            context.lineWidth = 1;
            line(context, 0, -40, 3, -37);
            line(context, 3, -40, 0, -37);
        } else {
            // He has started checking behind him.
            context.fillStyle = st.primaryTextColor;
            disc(context, worried ? -2.5 : 2.5, -39, 1.2);
        }

        context.restore();
    }

    function eggBody(context) {
        context.fillStyle = st.doorEggColor;
        context.strokeStyle = st.borderColor;
        context.lineWidth = 2;
        context.beginPath();
        context.moveTo(0, -32);
        context.bezierCurveTo(8, -32, 13, -18, 13, -10);
        context.bezierCurveTo(13, -3, 7, 0, 0, 0);
        context.bezierCurveTo(-7, 0, -13, -3, -13, -10);
        context.bezierCurveTo(-13, -18, -8, -32, 0, -32);
        context.closePath();
        context.fill();
        context.stroke();

        context.fillStyle = st.borderColor;
        disc(context, -5, -25, 1.3);
        disc(context, 5, -9, 1.5);
        disc(context, -6, -7, 1);
    }

    function clipShell(context, edgeY) {
        const points = crackPoints;

        context.beginPath();
        context.moveTo(points[0][0], points[0][1]);
        for (let index = 1; index < points.length; index++)
            context.lineTo(points[index][0], points[index][1]);
        context.lineTo(16, edgeY);
        context.lineTo(-16, edgeY);
        context.closePath();
        context.clip();
    }

    function paintCrack(context) {
        const points = crackPoints;
        const reach = Math.min(1, lit / Math.max(1, total)) * (points.length - 1);

        context.strokeStyle = st.cowPatchColor;
        context.lineWidth = 1.5;
        context.beginPath();
        context.moveTo(points[0][0], points[0][1]);
        for (let index = 1; index < points.length && index - 1 < reach; index++) {
            const part = Math.min(1, reach - (index - 1));
            const fromPoint = points[index - 1];
            const toPoint = points[index];

            context.lineTo(fromPoint[0] + (toPoint[0] - fromPoint[0]) * part, fromPoint[1] + (toPoint[1] - fromPoint[1]) * part);
        }
        context.stroke();
    }

    function paintEgg(context) {
        context.save();
        context.translate(eggX, floorY - 1);
        context.rotate(wobble);

        if (hatch <= 0) {
            eggBody(context);
            paintCrack(context);
        } else {
            context.save();
            clipShell(context, 4);
            eggBody(context);
            context.restore();

            // The lid goes up, over, and lands on the floor beside it.
            context.save();
            context.translate(-14 * hatch, 15 * hatch - Math.sin(hatch * Math.PI) * 16);
            context.rotate(-1.4 * hatch);
            clipShell(context, -40);
            eggBody(context);
            context.restore();
        }

        context.restore();
    }

    // Deliberately no relation to anything with acid for blood. It has three
    // eyes, a bad attitude, and the build of a tennis ball.
    function paintCreature(context) {
        if (hatch <= 0)
            return;

        const fromX = eggX;
        const fromY = floorY - 8 - rise * 20;
        const landX = manX - 1 + 27 * knock;
        const landY = floorY - 44 + 29 * knock;
        const x = fromX + (landX - fromX) * leap;
        const y = fromY + (landY - fromY) * leap - Math.sin(leap * Math.PI) * st.doorLeapHeight;
        const size = 11 * (1 + munch * 0.1);

        context.fillStyle = st.doorCreatureColor;
        for (const offset of [-6, 0, 6]) {
            context.beginPath();
            context.moveTo(x + offset - 3, y - size + 3);
            context.lineTo(x + offset, y - size - 4);
            context.lineTo(x + offset + 3, y - size + 3);
            context.closePath();
            context.fill();
        }
        disc(context, x, y, size);

        for (const offset of [-5, 0, 5]) {
            context.fillStyle = st.primaryTextColor;
            disc(context, x + offset, y - 3, 2.4);
            context.fillStyle = st.cowPatchColor;
            disc(context, x + offset + 1, y - 3, 1.1);
        }

        const mouthHeight = 2.5 + munch * 4;

        context.fillStyle = st.cowPatchColor;
        context.fillRect(x - 6, y + 2, 12, mouthHeight);
        context.fillStyle = st.primaryTextColor;
        for (const offset of [-5, -1, 3]) {
            context.beginPath();
            context.moveTo(x + offset, y + 2);
            context.lineTo(x + offset + 2, y + 2);
            context.lineTo(x + offset + 1, y + 4.5);
            context.closePath();
            context.fill();
        }
    }

    HabloSceneCanvas {
        id: canvas

        st: rootHabloSceneDoor.st
        onPaint: {
            const context = begin();
            const scene = rootHabloSceneDoor;

            context.lineCap = "round";

            scene.paintCorridor(context);
            scene.paintDoorway(context);

            // Walking out he goes behind the door; lying down he is in front of it.
            if (scene.won)
                scene.paintMan(context);

            scene.paintDoorPanel(context);
            scene.paintKeypad(context);
            scene.paintLights(context);

            if (!scene.won)
                scene.paintMan(context);

            scene.paintCreature(context);
            scene.paintEgg(context);
        }
    }
}
