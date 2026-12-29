import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// The air: each pollutant a layer of haze in its own colour, as high as there is of it,
// with a slow wave for an upper edge. The thickest is behind. Clean air is an empty card.
CityCard {
    id: rootCityAir

    required property QtObject words
    // Thickest first.
    required property var air
    // Its own heading, when the AI has one.
    property string title
    // 0..1: how far the haze has risen, for the entrance.
    property real fill: 1

    readonly property real room: height - ct.airTop
    readonly property var labels: words.labelTops(air.map(part => edge(part.amount) + 18), ct.labelStep, height - 16)

    function edge(amount) {
        return height - room * Math.max(0, Math.min(1, amount));
    }

    channel: 5

    // Clipping knows no round corners, so the haze is masked with the card's shape.
    Rectangle {
        id: cardShape

        anchors.fill: parent
        anchors.margins: 1
        radius: rootCityAir.radius - 1
        visible: false
        layer.enabled: true
    }

    Item {
        anchors.fill: cardShape
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cardShape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        // A count and not the list: a new answer moves the layers instead of making new ones.
        Repeater {
            model: rootCityAir.air.length

            Shape {
                id: haze

                required property int index

                readonly property var part: rootCityAir.air[index] || null
                readonly property bool crt: rootCityAir.ct.crt
                readonly property color tone: !part ? "transparent" : crt ? rootCityAir.ct.tubeColor : part.color
                property real amount: part ? part.amount : 0
                // Neighbours differ in length and speed, or they would move as one.
                readonly property real wave: rootCityAir.ct.waveLength * (1 + 0.27 * (index % 3))

                width: parent.width + wave
                height: parent.height
                y: parent.height - rootCityAir.room * Math.min(1, amount) * rootCityAir.fill
                preferredRendererType: Shape.CurveRenderer

                Behavior on amount {
                    NumberAnimation {
                        duration: 900
                        easing.type: Easing.InOutSine
                    }
                }

                // A tube has one colour, so there the layers differ in their dots. They are
                // drawn once and drift along with the wave.
                Canvas {
                    anchors.fill: parent
                    visible: haze.crt

                    onVisibleChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        const step = 18 - 5 * (haze.index % 3);

                        ctx.reset();
                        ctx.fillStyle = Qt.alpha(rootCityAir.ct.tubeColor, 0.35);
                        for (let row = 0, y = 20; y < height; y += step, row++)
                            for (let x = row % 2 * step / 2; x < width; x += step)
                                ctx.fillRect(x, y, 2, 2);
                    }
                }

                // One wave length and back to the start is no jump at all.
                NumberAnimation on x {
                    from: 0
                    to: -haze.wave
                    duration: rootCityAir.ct.waveDuration * (1 + 0.4 * (haze.index % 3))
                    loops: Animation.Infinite
                    running: rootCityAir.visible
                }

                ShapePath {
                    strokeWidth: 1.5
                    strokeColor: Qt.alpha(haze.tone, 0.6)
                    fillGradient: LinearGradient {
                        y1: 0
                        y2: rootCityAir.room

                        GradientStop {
                            position: 0
                            color: Qt.alpha(haze.tone, haze.crt ? 0.12 + 0.1 * haze.index : 0.3)
                        }

                        GradientStop {
                            position: 1
                            color: Qt.alpha(haze.tone, haze.crt ? 0.05 + 0.06 * haze.index : 0.1)
                        }
                    }

                    PathPolyline {
                        path: rootCityAir.outline(haze.width, haze.height, haze.wave)
                    }
                }
            }
        }
    }

    Text {
        x: rootCityAir.ct.padding
        y: rootCityAir.ct.padding
        text: rootCityAir.title.length > 0 ? rootCityAir.title : rootCityAir.air.length > 0 ? "In the air" : "Clean air"
        color: rootCityAir.ct.dimColor
        font.family: rootCityAir.ct.fontFamily
        font.pixelSize: rootCityAir.ct.bodyPixelSize
    }

    Repeater {
        model: rootCityAir.air.length

        Item {
            id: label

            required property int index

            readonly property var part: rootCityAir.air[index] || null

            x: rootCityAir.ct.padding
            y: rootCityAir.labels[index] ?? 0
            width: rootCityAir.width - rootCityAir.ct.padding * 2
            height: rootCityAir.ct.labelStep
            opacity: rootCityAir.fill

            Text {
                id: share

                anchors.right: parent.right
                text: label.part ? rootCityAir.words.percent(label.part.amount) : ""
                color: rootCityAir.ct.textColor
                font.family: rootCityAir.ct.fontFamily
                font.pixelSize: rootCityAir.ct.titlePixelSize
                font.weight: Font.Light
            }

            Text {
                id: name

                width: parent.width - share.width - 16
                text: label.part ? rootCityAir.words.title(label.part.name) : ""
                textFormat: Text.PlainText
                color: rootCityAir.ct.textColor
                font.family: rootCityAir.ct.fontFamily
                font.pixelSize: rootCityAir.ct.titlePixelSize
                font.weight: Font.Light
                elide: Text.ElideRight
            }

            Text {
                anchors.top: name.bottom
                visible: text.length > 0
                text: label.part ? rootCityAir.words.join([label.part.chemical || "", label.part.color || ""]) : ""
                textFormat: Text.PlainText
                color: rootCityAir.ct.dimColor
                font.family: rootCityAir.ct.fontFamily
                font.pixelSize: rootCityAir.ct.smallPixelSize
            }
        }
    }

    // The wave on top, and the rest of the card below. The sides and the bottom lie
    // outside the card, where nobody sees their stroke.
    function outline(width, height, wave) {
        const points = [];
        const step = 6;

        for (let x = -step * 2; x <= width + step * 2; x += step)
            points.push(Qt.point(x, ct.waveHeight * Math.sin(x / wave * 2 * Math.PI)));
        points.push(Qt.point(width + step * 2, height + 20));
        points.push(Qt.point(-step * 2, height + 20));
        points.push(points[0]);
        return points;
    }
}
