import QtQuick
import QtQuick.Effects

// The frame of everything on the city page. A pane of glass or, with
// `ct.crt`, an old green screen: glass, glow, scanlines, a beam on its way down. The
// colours come from the theme either way, so what is inside need not know which it is.
Rectangle {
    id: rootCityCard

    required property QtObject ct
    // Tells the tubes apart, so that no two flicker together.
    property int channel: 1
    // The light of this tube.
    property color glow: ct.tubeColor
    // False for a screen the AI has not got.
    property bool taken: ct.ai
    // What the edge of the glass catches.
    property color edge: ct.textColor
    property color farEdge: ct.accentColor
    // Its turn when the page starts; -1 for one that is simply there.
    property int bootOrder: -1
    readonly property bool booting: bootOrder >= ct.powered
    default property alias content: inside.data

    readonly property bool glowing: ct.crt && visible

    onBootingChanged: glitch()

    radius: ct.radius
    color: ct.cardColor
    border.width: ct.crt ? 2 : 0
    border.color: ct.borderColor
    clip: true

    // Clicks on the card are not clicks on the backdrop.
    MouseArea {
        anchors.fill: parent
    }

    // The glass: a sheen from the top left, and an edge that is bright where the light
    // comes in and where it leaves.
    Canvas {
        id: glass

        readonly property string paints: [rootCityCard.edge, rootCityCard.farEdge, width, height, visible].join()

        anchors.fill: parent
        visible: !rootCityCard.ct.crt

        onPaintsChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            const round = rootCityCard.radius;
            const across = stops => {
                const light = ctx.createLinearGradient(0, 0, width, height);

                stops.forEach(stop => light.addColorStop(stop[0], String(Qt.alpha(stop[1], stop[2]))));
                return light;
            };
            const edge = rootCityCard.edge;
            const far = rootCityCard.farEdge;

            ctx.reset();
            ctx.beginPath();
            ctx.roundedRect(0, 0, width, height, round, round);
            ctx.fillStyle = across([[0, edge, 0.15], [0.32, edge, 0.045], [0.33, edge, 0.02], [0.75, edge, 0.01], [1, far, 0.1]]);
            ctx.fill();

            ctx.beginPath();
            ctx.roundedRect(0.75, 0.75, width - 1.5, height - 1.5, round - 0.75, round - 0.75);
            ctx.lineWidth = 1.5;
            ctx.strokeStyle = across([[0, edge, 0.7], [0.3, edge, 0.16], [0.7, edge, 0.1], [1, far, 0.65]]);
            ctx.stroke();
        }
    }

    Item {
        id: light

        anchors.fill: parent
        transform: Translate {
            id: slip
        }
        layer.enabled: rootCityCard.ct.crt
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: rootCityCard.glow
            shadowBlur: 0.8
            shadowOpacity: 0.7
        }

        Item {
            id: inside

            anchors.fill: parent
            visible: !stare.active && !rootCityCard.booting
        }

        Loader {
            anchors.fill: parent
            active: rootCityCard.booting

            sourceComponent: CityBoot {
                ct: rootCityCard.ct
                order: rootCityCard.bootOrder
            }
        }

        // This card's piece of the one large eye.
        Loader {
            id: stare

            readonly property Item stage: rootCityCard.ct.stage

            active: stage !== null && rootCityCard.taken && !rootCityCard.booting
            onActiveChanged: rootCityCard.glitch()

            sourceComponent: Item {
                id: piece

                readonly property point origin: rootCityCard.mapToItem(stare.stage, 0, 0)

                x: -origin.x
                y: -origin.y
                width: stare.stage ? stare.stage.width : 0
                height: stare.stage ? stare.stage.height : 0

                CityEye {
                    tone: rootCityCard.ct.textColor
                    k: piece.height / 118
                    wide: piece.width * 0.96 / (180 * k)
                    gaze: rootCityCard.ct.gaze
                    blinkTime: 1700
                }
            }
        }
    }

    // While the AI plays with it, the picture slips now and then.
    Timer {
        interval: 2500 + 900 * rootCityCard.channel
        repeat: true
        running: rootCityCard.ct.ai && rootCityCard.visible
        onTriggered: {
            interval = 2000 + Math.random() * 9000;
            rootCityCard.glitch();
        }
    }

    SequentialAnimation {
        id: slipping

        NumberAnimation {
            target: slip
            property: "x"
            to: 16
            duration: 40
        }

        NumberAnimation {
            target: slip
            property: "x"
            to: -10
            duration: 60
        }

        NumberAnimation {
            target: slip
            property: "x"
            to: 0
            duration: 40
        }
    }

    // It never quite holds still.
    SequentialAnimation {
        running: rootCityCard.glowing
        loops: Animation.Infinite
        onStopped: light.opacity = 1

        PauseAnimation {
            duration: 1900 + 370 * rootCityCard.channel
        }

        NumberAnimation {
            target: light
            property: "opacity"
            to: 0.88
            duration: 90
        }

        NumberAnimation {
            target: light
            property: "opacity"
            to: 1
            duration: 140
        }

        PauseAnimation {
            duration: 5200 - 410 * rootCityCard.channel
        }

        NumberAnimation {
            target: light
            property: "opacity"
            to: 0.94
            duration: 60
        }

        NumberAnimation {
            target: light
            property: "opacity"
            to: 1
            duration: 60
        }
    }

    // Scanlines, and glass that is darker towards the edge.
    Canvas {
        anchors.fill: parent
        anchors.margins: 2
        visible: rootCityCard.ct.crt

        onVisibleChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            const round = rootCityCard.radius - 2;

            ctx.reset();
            ctx.beginPath();
            ctx.roundedRect(0, 0, width, height, round, round);
            ctx.clip();

            ctx.fillStyle = "rgba(0, 0, 0, 0.28)";
            for (let y = 0; y < height; y += 3)
                ctx.fillRect(0, y, width, 1);

            const reach = Math.max(width, height);
            const shade = ctx.createRadialGradient(width / 2, height / 2, reach * 0.3, width / 2, height / 2, reach * 0.75);
            shade.addColorStop(0, "rgba(0, 0, 0, 0)");
            shade.addColorStop(1, "rgba(0, 0, 0, 0.45)");
            ctx.fillStyle = shade;
            ctx.fillRect(0, 0, width, height);
        }
    }

    // The beam, on its way down.
    Rectangle {
        id: beam

        visible: rootCityCard.ct.crt
        x: 2
        width: parent.width - 4
        height: 40
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "transparent"
            }

            GradientStop {
                position: 1
                color: Qt.alpha(rootCityCard.glow, 0.06)
            }
        }

        NumberAnimation on y {
            running: rootCityCard.glowing
            from: rootCityCard.radius
            to: rootCityCard.height - beam.height - rootCityCard.radius
            duration: 4300 + 530 * rootCityCard.channel
            loops: Animation.Infinite
        }
    }

    function glitch() {
        slipping.restart();
    }
}
