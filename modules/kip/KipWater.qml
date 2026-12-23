import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "KipDrop.js" as Drop
import "KipWater.js" as Water

// The picture at the top of KIP, ending in moving water instead of a fade. Typing
// drops ripples into it and the robot floats along next to the cursor.
// The panel owns placement; this moves only while `running`.
Item {
    id: rootKipWater

    required property QtObject kipTheme
    property string source: ""
    property string iconFontFamily: ""
    property bool running: false
    // Where the card starts inside this item, and where the water rests.
    property real topInset: 0
    // How much wider than the card this is on each side: spare picture for the honey.
    property real sideInset: 0
    property real restLine: 0
    // The text cursor, in this item's coordinates.
    property real cursorX: 0

    property real time: 0
    property var drops: []
    readonly property real pointStep: 12

    function drop(x: real, strength: real): void {
        if (running)
            drops = Water.add(drops, {
                x: x,
                born: time,
                strength: strength
            }, kipTheme.waterMaxDrops);
    }

    function surfaceY(x: real): real {
        return restLine - Water.height(x, time, kipTheme.waterSwell, 0, drops);
    }

    // The waterline from left to right, lifted above the front one for the waves behind.
    function line(lift: real, phase: real): list<point> {
        const points = [];

        for (let x = 0; x < width + pointStep; x += pointStep)
            points.push(Qt.point(Math.min(x, width), restLine - lift - Water.height(x, time, kipTheme.waterSwell, phase, drops)));
        return points;
    }

    function closed(points: list<point>, bottom: real): list<point> {
        return points.concat([Qt.point(width, bottom), Qt.point(0, bottom), points[0]]);
    }

    // The card's top edge closed by the front wave. One polyline on purpose: a
    // PathPolyline starts a new shape, so it cannot continue another path.
    function aboveOutline(): list<point> {
        const edge = Drop.topEdge(width - sideInset * 2, kipTheme.cardRadius, 0, 0).map(point => Qt.point(point.x + sideInset, point.y + topInset));

        return edge.concat(frontLine.slice().reverse(), [edge[0]]);
    }

    readonly property list<point> frontLine: line(0, 0)

    FrameAnimation {
        running: rootKipWater.running
        // The swell is slow enough for every third frame; ripples get them all.
        property real waited: 0

        onTriggered: {
            waited += Math.min(frameTime, 0.05);
            if (currentFrame % 3 !== 0 && !Water.rippling(rootKipWater.drops, rootKipWater.time))
                return;
            rootKipWater.time += waited;
            waited = 0;
        }
    }

    // Everything above the water. The mask cuts it along the front wave, so the robot
    // sits in the water and not on top of a line.
    Item {
        id: above

        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: aboveMask
        }

        Image {
            anchors.fill: parent
            source: rootKipWater.source
            sourceSize.width: rootKipWater.width
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: rootKipWater.kipTheme.headerImageAlign === "top" ? Image.AlignTop : rootKipWater.kipTheme.headerImageAlign === "bottom" ? Image.AlignBottom : Image.AlignVCenter
            // A quick opening is over before the wallpaper is decoded; it fades in then.
            opacity: status === Image.Ready ? rootKipWater.kipTheme.headerImageOpacity : 0
            asynchronous: true
            cache: false

            Behavior on opacity {
                NumberAnimation {
                    duration: rootKipWater.kipTheme.contentFadeDuration
                }
            }
        }

        // Keeps the title and KIP's line readable over any wallpaper.
        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: rootKipWater.kipTheme.waterScrimColor
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(rootKipWater.kipTheme.waterScrimColor, 0)
                }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: rootKipWater.kipTheme.waterFarColor

                PathPolyline {
                    path: rootKipWater.closed(rootKipWater.line(20, 2.1), rootKipWater.height)
                }
            }
        }

        Text {
            id: robot

            property real floatX: Math.max(rootKipWater.sideInset + 40, Math.min(rootKipWater.width - rootKipWater.sideInset - 60, rootKipWater.cursorX + rootKipWater.kipTheme.robotLead))

            Behavior on floatX {
                enabled: rootKipWater.running

                SpringAnimation {
                    spring: 1.6
                    damping: 0.24
                    epsilon: 0.2
                }
            }

            x: floatX - width / 2
            y: rootKipWater.surfaceY(floatX) - height * 0.84
            rotation: Water.lean(floatX, rootKipWater.time, rootKipWater.kipTheme.waterSwell, 0, rootKipWater.drops)
            text: rootKipWater.kipTheme.kipIcon
            color: rootKipWater.kipTheme.accentColor
            font.family: rootKipWater.iconFontFamily
            font.pixelSize: rootKipWater.kipTheme.robotPixelSize
            style: Text.Raised
            styleColor: rootKipWater.kipTheme.messageShadowColor
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: rootKipWater.kipTheme.waterNearColor

                PathPolyline {
                    path: rootKipWater.closed(rootKipWater.line(9, 4.4), rootKipWater.height)
                }
            }
        }
    }

    // Must stay in the scene to keep following the animation: hidden, the mask is lost
    // and the picture turns into a plain rectangle. So it is only next to invisible.
    ShaderEffectSource {
        id: aboveMask

        anchors.fill: parent
        z: -1
        opacity: 0.004
        sourceItem: maskShape
        hideSource: true
        live: true
    }

    Shape {
        id: maskShape

        width: rootKipWater.width
        height: rootKipWater.height
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: "white"

            PathPolyline {
                path: rootKipWater.aboveOutline()
            }
        }
    }

    // The water itself: a tint that sinks away into the card, and light on the crest.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1

            fillGradient: LinearGradient {
                x1: 0
                y1: rootKipWater.restLine - 10
                x2: 0
                y2: rootKipWater.height

                GradientStop {
                    position: 0
                    color: rootKipWater.kipTheme.waterColor
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(rootKipWater.kipTheme.waterColor, 0)
                }
            }

            PathPolyline {
                path: rootKipWater.closed(rootKipWater.frontLine, rootKipWater.height)
            }
        }

        ShapePath {
            strokeWidth: 2
            strokeColor: rootKipWater.kipTheme.waterCrestColor
            fillColor: "transparent"

            PathPolyline {
                path: rootKipWater.frontLine
            }
        }
    }
}
