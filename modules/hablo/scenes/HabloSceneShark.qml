import QtQuick

// A nod to an old C64 torture screen, drawn our own way and without its clock.
// On the left a snow creature shoves one snowball into the pool per miss, and each
// one lifts the water. Your friend hangs above it on a rope, swinging harder as
// it rises; a fin circles closer. On the last miss the shark comes up for him.
// A win drains the pool and the snow creature sits down, defeated.
Item {
    id: rootHabloSceneShark

    required property QtObject st
    required property int stage
    required property int total
    required property bool lost
    required property bool won

    // Trails stage: it only rises once the ball has landed.
    property real level: 0
    // 0..1 for one snowball: pushed along the ledge, then over the edge.
    property real push: 0
    // 0..1 for the shark's jump: up to the friend, then back down.
    property real leap: 0
    // -1..1 along the fin's patrol.
    property real fin: 0
    property real swingPhase: 0
    // Which way the fin is swimming, so its point faces forward.
    property bool finGoingRight: true
    property real lastFin: 0

    readonly property real share: total > 0 ? Math.min(1, level / total) : 0
    readonly property real ledgeEdge: 38
    // Above the highest water, or the pool would pour over onto the snow creature.
    readonly property real ledgeTop: 44
    readonly property real waterLow: 118
    // Just over the friend's feet, so the last notch has them in the water.
    readonly property real waterHigh: 52
    readonly property real waterY: waterLow - (waterLow - waterHigh) * share
    readonly property real ropeX: 104
    readonly property real ropeTop: 4
    readonly property real friendY: 40
    readonly property real ballRadius: 5
    readonly property real ballRestX: 30
    readonly property real ballRestY: ledgeTop - ballRadius
    readonly property bool eaten: leap >= 0.5
    readonly property real swingAngle: Math.sin(swingPhase) * (st.sharkSwingMin + (st.sharkSwingMax - st.sharkSwingMin) * share)

    clip: true

    onLevelChanged: world.requestPaint()
    onPushChanged: world.requestPaint()
    onLeapChanged: world.requestPaint()
    onEatenChanged: friend.requestPaint()

    onFinChanged: {
        finGoingRight = fin >= lastFin;
        lastFin = fin;
        world.requestPaint();
    }

    onStageChanged: {
        if (stage === 0) {
            shove.stop();
            strike.stop();
            push = 0;
            leap = 0;
            level = 0;
            friend.requestPaint();
            return;
        }
        shove.restart();
    }

    onLostChanged: {
        if (lost)
            strike.restart();
    }

    onWonChanged: {
        if (won) {
            level = 0;
            world.requestPaint();
        }
    }

    Behavior on level {
        NumberAnimation {
            duration: rootHabloSceneShark.st.sharkRiseDuration
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: shove

        NumberAnimation {
            target: rootHabloSceneShark
            property: "push"
            from: 0
            to: 1
            duration: rootHabloSceneShark.st.sharkPushDuration
        }

        ScriptAction {
            script: {
                rootHabloSceneShark.level = rootHabloSceneShark.stage;
                rootHabloSceneShark.push = 0;
            }
        }
    }

    // Waits for the last ball and the rise, then jumps.
    SequentialAnimation {
        id: strike

        PauseAnimation {
            duration: rootHabloSceneShark.st.sharkPushDuration + rootHabloSceneShark.st.sharkRiseDuration
        }

        NumberAnimation {
            target: rootHabloSceneShark
            property: "leap"
            from: 0
            to: 1
            duration: rootHabloSceneShark.st.sharkLeapDuration
        }
    }

    SequentialAnimation on fin {
        loops: Animation.Infinite

        NumberAnimation {
            from: -1
            to: 1
            duration: rootHabloSceneShark.st.sharkFinDuration
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            from: 1
            to: -1
            duration: rootHabloSceneShark.st.sharkFinDuration
            easing.type: Easing.InOutSine
        }
    }

    NumberAnimation on swingPhase {
        from: 0
        to: Math.PI * 2
        duration: rootHabloSceneShark.st.sharkSwingDuration
        loops: Animation.Infinite
    }

    function disc(context, x, y, radius) {
        context.beginPath();
        context.arc(x, y, radius, 0, Math.PI * 2);
        context.fill();
    }

    function line(context, fromX, fromY, toX, toY) {
        context.beginPath();
        context.moveTo(fromX, fromY);
        context.lineTo(toX, toY);
        context.stroke();
    }

    // Round, fluffy, two eyes. Leans into the push; slumps when it has lost.
    function paintSnowCreature(context) {
        const lean = push < 0.5 ? Math.sin(push * 2 * Math.PI / 2) : Math.cos((push - 0.5) * 2 * Math.PI / 2);
        const x = 16 + lean * 8;
        const y = won ? ledgeTop - 8 : ledgeTop - 11;

        context.fillStyle = st.sharkSnowColor;
        disc(context, x, y, won ? 9 : 10);
        for (let tuft = 0; tuft < 7; tuft++) {
            const angle = Math.PI + tuft * Math.PI / 6;

            disc(context, x + Math.cos(angle) * 9, y + Math.sin(angle) * 9, 2.6);
        }

        context.strokeStyle = st.sharkInkColor;
        context.fillStyle = st.sharkInkColor;
        context.lineWidth = 1.2;
        if (won) {
            line(context, x - 1, y - 2, x + 3, y - 2);
            line(context, x + 5, y - 2, x + 9, y - 2);
        } else {
            disc(context, x + 2, y - 2, 1.4);
            disc(context, x + 7, y - 2, 1.4);
        }
    }

    function paintBall(context) {
        let x = ballRestX;
        let y = ballRestY;
        let landed = false;

        if (push > 0 && push < 0.5) {
            x = ballRestX + (ledgeEdge - ballRestX + ballRadius) * push * 2;
        } else if (push >= 0.5) {
            const fall = (push - 0.5) * 2;

            x = ledgeEdge + ballRadius + 14 * fall;
            y = ballRestY + (waterY - ballRestY) * fall * fall;
            landed = fall > 0.8;
        }

        // No fresh ball once it is over either way.
        if (push === 0 && (lost || won))
            return;

        if (landed) {
            context.strokeStyle = st.sharkSnowColor;
            context.lineWidth = 1.2;
            context.beginPath();
            context.arc(x, waterY, 6, Math.PI * 1.1, Math.PI * 1.9);
            context.stroke();
            return;
        }

        context.fillStyle = st.sharkSnowColor;
        disc(context, x, y, ballRadius);
    }

    // Closer to the rope as the water rises; the pointed edge faces where it swims.
    function paintFin(context) {
        if (leap > 0 && leap < 1)
            return;

        const reach = 36 * (1 - share * 0.7);
        const x = ropeX + fin * reach;
        const heading = fin < 0.99 && fin > -0.99 ? (finGoingRight ? 1 : -1) : 0;

        context.fillStyle = st.sharkColor;
        context.beginPath();
        context.moveTo(x - 6, waterY);
        context.lineTo(x + 6, waterY);
        context.lineTo(x - heading * 2, waterY - 9);
        context.closePath();
        context.fill();
    }

    // Straight up under the rope, jaws open on the way up, shut on the way down.
    function paintShark(context) {
        if (leap <= 0 || leap >= 1)
            return;

        const rise = leap < 0.5 ? leap * 2 : (1 - leap) * 2;
        const top = waterY + 14 - (waterY + 14 - friendY + 8) * Math.sin(rise * Math.PI / 2);

        context.fillStyle = st.sharkColor;
        context.beginPath();
        context.ellipse(ropeX - 8, top, 16, 40);
        context.fill();

        context.fillStyle = st.sharkInkColor;
        disc(context, ropeX - 3, top + 12, 1.4);

        // A wide open mouth across the snout, teeth on both jaws.
        if (!eaten) {
            context.beginPath();
            context.moveTo(ropeX - 8, top + 2);
            context.lineTo(ropeX, top + 12);
            context.lineTo(ropeX + 8, top + 2);
            context.lineTo(ropeX, top + 5);
            context.closePath();
            context.fill();
            context.fillStyle = st.sharkSnowColor;
            for (let tooth = 0; tooth < 4; tooth++) {
                const side = tooth < 2 ? -1 : 1;
                const step = tooth % 2;
                const x = ropeX + side * (3 + step * 3);

                context.beginPath();
                context.moveTo(x - 1.2, top + 3.2 + step * 0.6);
                context.lineTo(x, top + 6 + step);
                context.lineTo(x + 1.2, top + 3.2 + step * 0.6);
                context.fill();
            }
        } else {
            context.strokeStyle = st.sharkInkColor;
            context.lineWidth = 1;
            line(context, ropeX - 6, top + 6, ropeX + 6, top + 6);
        }
    }

    // The friend and the rope turn around the beam, so they sit on their own canvas
    // and swing by transform, without repainting every frame.
    HabloSceneCanvas {
        id: friend

        st: rootHabloSceneShark.st
        transform: Rotation {
            origin.x: rootHabloSceneShark.ropeX
            origin.y: rootHabloSceneShark.ropeTop
            angle: rootHabloSceneShark.swingAngle
        }
        onPaint: {
            const scene = rootHabloSceneShark;
            const context = begin();
            const x = scene.ropeX;
            const y = scene.friendY;

            context.lineCap = "round";
            context.strokeStyle = scene.st.secondaryTextColor;
            context.lineWidth = 1.5;
            scene.line(context, x, scene.ropeTop, x, y - 14);

            if (scene.eaten)
                return;

            // Arms up to the rope, body, two dangling feet.
            context.strokeStyle = scene.st.sharkFriendColor;
            context.lineWidth = 2;
            scene.line(context, x - 5, y - 6, x - 1, y - 14);
            scene.line(context, x + 5, y - 6, x + 1, y - 14);
            scene.line(context, x - 3, y + 7, x - 4, y + 17);
            scene.line(context, x + 3, y + 7, x + 4, y + 17);

            context.fillStyle = scene.st.sharkFriendColor;
            scene.disc(context, x, y, 8);

            context.fillStyle = scene.st.sharkInkColor;
            scene.disc(context, x - 3, y - 1, 1.3);
            scene.disc(context, x + 3, y - 1, 1.3);
            context.strokeStyle = scene.st.sharkInkColor;
            context.lineWidth = 1;
            context.beginPath();
            context.arc(x, y + 4, 2, 0, Math.PI * 2);
            context.stroke();
        }
    }

    HabloSceneCanvas {
        id: world

        st: rootHabloSceneShark.st
        onPaint: {
            const scene = rootHabloSceneShark;
            const context = begin();

            context.lineCap = "round";

            // The beam the rope hangs from.
            context.strokeStyle = scene.st.secondaryTextColor;
            context.lineWidth = 2.5;
            scene.line(context, 62, scene.ropeTop, 148, scene.ropeTop);

            // The ledge, with snow on top.
            context.fillStyle = scene.st.sharkLedgeColor;
            context.fillRect(0, scene.ledgeTop, scene.ledgeEdge, scene.height - scene.ledgeTop);
            context.fillStyle = scene.st.sharkSnowColor;
            context.fillRect(0, scene.ledgeTop, scene.ledgeEdge, 2);

            scene.paintShark(context);

            // Water over the shark's tail and the friend's feet.
            context.fillStyle = scene.st.sharkWaterColor;
            context.fillRect(scene.ledgeEdge, scene.waterY, scene.width - scene.ledgeEdge, scene.height - scene.waterY);
            context.strokeStyle = scene.st.sharkWaterLineColor;
            context.lineWidth = 1;
            scene.line(context, scene.ledgeEdge, scene.waterY, scene.width, scene.waterY);

            scene.paintFin(context);
            scene.paintSnowCreature(context);
            scene.paintBall(context);
        }
    }
}
