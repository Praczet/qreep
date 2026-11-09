import QtQuick

// A squat one-eyed station and a small planet. Each miss lights one ray; on the
// last one they meet, the main beam fires and the planet stops being a planet.
// Rays are spread along the station's front, so any number of lives fits.
Item {
    id: rootHabloSceneStation

    required property QtObject st
    required property int stage
    required property int total
    required property bool lost
    required property bool won

    // Trails stage so each ray grows instead of appearing. A win switches it off.
    property real lit: won ? 0 : stage
    property real fire: 0
    property real blast: 0
    property real retreat: 0

    readonly property real stationX: 36
    readonly property real stationY: 42
    readonly property real stationRadius: 26
    readonly property real planetX: width - 30
    readonly property real planetY: height - 32
    readonly property real planetRadius: 18
    readonly property real aim: Math.atan2(planetY - stationY, planetX - stationX)
    readonly property real focusX: stationX + Math.cos(aim) * st.stationFocusDistance
    readonly property real focusY: stationY + Math.sin(aim) * st.stationFocusDistance

    clip: true

    onLitChanged: canvas.requestPaint()
    onFireChanged: canvas.requestPaint()
    onBlastChanged: canvas.requestPaint()
    onRetreatChanged: canvas.requestPaint()

    onStageChanged: {
        if (stage === 0) {
            strike.stop();
            leave.stop();
            fire = 0;
            blast = 0;
            retreat = 0;
        }
        canvas.requestPaint();
    }

    onLostChanged: {
        if (lost)
            strike.start();
    }

    onWonChanged: {
        if (won && stage > 0)
            leave.start();
    }

    Behavior on lit {
        enabled: rootHabloSceneStation.stage > 0 || rootHabloSceneStation.won

        NumberAnimation {
            duration: rootHabloSceneStation.st.stationRayDuration
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: strike

        PauseAnimation {
            duration: rootHabloSceneStation.st.stationRayDuration
        }

        NumberAnimation {
            target: rootHabloSceneStation
            property: "fire"
            to: 1
            duration: rootHabloSceneStation.st.stationFireDuration
            easing.type: Easing.InQuad
        }

        NumberAnimation {
            target: rootHabloSceneStation
            property: "blast"
            to: 1
            duration: rootHabloSceneStation.st.stationBlastDuration
            easing.type: Easing.OutCubic
        }
    }

    NumberAnimation {
        id: leave

        target: rootHabloSceneStation
        property: "retreat"
        to: rootHabloSceneStation.st.stationRetreatDistance
        duration: rootHabloSceneStation.st.stationRetreatDuration
        easing.type: Easing.InCubic
    }

    function emitter(index) {
        const offset = total > 1 ? index / (total - 1) * 2 - 1 : 0;
        const angle = aim + offset * st.stationSpread;

        return {
            x: stationX + Math.cos(angle) * stationRadius,
            y: stationY + Math.sin(angle) * stationRadius
        };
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

    function paintStation(context) {
        context.lineWidth = 2;
        context.strokeStyle = st.borderColor;
        context.fillStyle = st.stationColor;

        line(context, stationX, stationY - stationRadius, stationX, stationY - stationRadius - 11);
        context.fillStyle = st.rayColor;
        disc(context, stationX, stationY - stationRadius - 12, 2.5);

        context.fillStyle = st.stationColor;
        context.beginPath();
        for (let corner = 0; corner < 8; corner++) {
            const angle = corner * Math.PI / 4 + Math.PI / 8;
            const x = stationX + Math.cos(angle) * stationRadius;
            const y = stationY + Math.sin(angle) * stationRadius;

            if (corner === 0)
                context.moveTo(x, y);
            else
                context.lineTo(x, y);
        }
        context.closePath();
        context.fill();
        context.stroke();

        // One eye, always on the planet.
        context.fillStyle = st.primaryTextColor;
        disc(context, stationX, stationY, 9);
        context.fillStyle = st.cowPatchColor;
        disc(context, stationX + Math.cos(aim) * 4, stationY + Math.sin(aim) * 4, 4);
        context.lineWidth = 3;
        context.strokeStyle = st.borderColor;
        line(context, stationX - 13, stationY - 15, stationX + 8, stationY - 9);
    }

    function paintRays(context) {
        context.lineWidth = 1.5;
        context.strokeStyle = st.rayColor;

        for (let index = 0; index < total; index++) {
            const point = emitter(index);
            const progress = Math.max(0, Math.min(1, lit - index));

            context.fillStyle = progress > 0 ? st.rayColor : st.borderColor;
            disc(context, point.x, point.y, 2);

            if (progress > 0)
                line(context, point.x, point.y, point.x + (focusX - point.x) * progress, point.y + (focusY - point.y) * progress);
        }

        if (fire > 0 && blast < 1) {
            context.globalAlpha = 1 - blast;
            context.lineWidth = 4;
            context.strokeStyle = st.wrongColor;
            line(context, focusX, focusY, focusX + (planetX - focusX) * fire, focusY + (planetY - focusY) * fire);
            context.globalAlpha = 1;
        }
    }

    function paintPlanet(context) {
        const worried = stage >= total - 2;

        context.fillStyle = st.planetColor;
        disc(context, planetX, planetY, planetRadius);

        context.fillStyle = st.cowPatchColor;
        disc(context, planetX - 6, planetY - 4, 2);
        disc(context, planetX + 6, planetY - 4, 2);

        context.lineWidth = 2;
        context.strokeStyle = st.cowPatchColor;
        context.beginPath();
        if (worried)
            context.arc(planetX, planetY + 7, 3.5, 0, Math.PI * 2);
        else
            context.arc(planetX, planetY + 2, 8, 0.25, Math.PI - 0.25);
        context.stroke();
    }

    function paintDebris(context) {
        context.fillStyle = st.planetColor;
        for (let piece = 0; piece < 10; piece++) {
            const angle = piece * Math.PI * 2 / 10 + 0.3;
            const distance = 6 + (16 + piece % 3 * 9) * blast;

            disc(context, planetX + Math.cos(angle) * distance, planetY + Math.sin(angle) * distance, 2.5 + piece % 3);
        }

        context.globalAlpha = (1 - blast) * 0.85;
        context.fillStyle = st.rayColor;
        disc(context, planetX, planetY, planetRadius + blast * 26);
        context.globalAlpha = 1;
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        onPaint: {
            const context = getContext("2d");
            const scene = rootHabloSceneStation;

            context.clearRect(0, 0, width, height);

            context.fillStyle = scene.st.guideColor;
            for (let star = 0; star < 14; star++)
                scene.disc(context, (star * 47 + 11) % width, (star * 29 + 5) % height, 0.8);

            if (scene.blast > 0)
                scene.paintDebris(context);
            else
                scene.paintPlanet(context);

            context.save();
            context.translate(-scene.retreat, 0);
            scene.paintRays(context);
            scene.paintStation(context);
            context.restore();
        }
    }
}
