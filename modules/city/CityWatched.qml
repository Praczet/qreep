import QtQuick
import QtQuick.Shapes

// THE ONE: Mr OnOne is watched, on a CityTube. A heat camera on him that never holds
// still, and what the watcher types. In the measures of the tube's picture, 276 x 296.
Item {
    id: rootCityWatched

    required property color tone
    // What is cold in front of him.
    required property color dark
    required property real k
    // CityText.noone(): { state, status, camera, where, notes, foot }
    property var file: null

    readonly property string whereabouts: file ? file.state : ""
    readonly property bool lost: whereabouts === "missing"
    readonly property string person: "M46 42A14 16 0 1 1 74 42A14 16 0 1 1 46 42ZM28 92Q28 64 50 62H70Q92 64 92 92Z"
    property int note: 0
    property int typed: 0
    property date clock: new Date()
    property bool tick: true
    readonly property string says: file ? file.notes[note % file.notes.length] : ""

    anchors.fill: parent
    onSaysChanged: typed = 0

    Timer {
        interval: 1000
        repeat: true
        running: rootCityWatched.visible
        onTriggered: {
            rootCityWatched.clock = new Date();
            rootCityWatched.tick = !rootCityWatched.tick;
        }
    }

    Timer {
        interval: 55
        repeat: true
        running: rootCityWatched.visible && rootCityWatched.typed < rootCityWatched.says.length
        onTriggered: rootCityWatched.typed++
    }

    Timer {
        interval: 7000
        repeat: true
        running: rootCityWatched.visible
        onTriggered: rootCityWatched.note++
    }

    component Words: Text {
        property real size: 13

        color: rootCityWatched.tone
        textFormat: Text.PlainText
        font.family: "Nimbus Sans Narrow"
        font.weight: Font.Bold
        font.pixelSize: size * rootCityWatched.k
    }

    component Small: Text {
        color: rootCityWatched.tone
        textFormat: Text.PlainText
        font.family: "monospace"
        font.pixelSize: 9.5 * rootCityWatched.k
    }

    Words {
        x: 20 * rootCityWatched.k
        y: 9 * rootCityWatched.k
        text: "THE ONE"
        size: 34
        font.letterSpacing: 2 * rootCityWatched.k
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 20 * rootCityWatched.k
        y: 21 * rootCityWatched.k
        spacing: 5 * rootCityWatched.k

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 9 * rootCityWatched.k
            height: width
            radius: width / 2
            color: rootCityWatched.tone
            opacity: rootCityWatched.tick ? 1 : 0.15
        }

        Words {
            text: "REC"
        }
    }

    Words {
        x: 20 * rootCityWatched.k
        y: 47 * rootCityWatched.k
        text: "Mr OnOne  →  " + (rootCityWatched.file ? rootCityWatched.file.status : "")
        size: 16
    }

    // The camera, 236 x 128.
    Item {
        id: camera

        x: 20 * rootCityWatched.k
        y: 72 * rootCityWatched.k
        width: 236 * rootCityWatched.k
        height: 128 * rootCityWatched.k
        clip: true

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(rootCityWatched.tone, 0.1)
        }

        Item {
            id: view

            property real zoom: 1

            width: 236
            height: 128
            scale: rootCityWatched.k
            transformOrigin: Item.TopLeft
            // In on his face, and out again.
            transform: Scale {
                origin.x: 118
                origin.y: 74
                xScale: view.zoom
                yScale: view.zoom
            }

            SequentialAnimation on zoom {
                running: rootCityWatched.visible && !rootCityWatched.lost
                loops: Animation.Infinite
                alwaysRunToEnd: true

                PauseAnimation {
                    duration: 5200
                }

                NumberAnimation {
                    to: 1.6
                    duration: 420
                    easing.type: Easing.OutCubic
                }

                PauseAnimation {
                    duration: 3600
                }

                NumberAnimation {
                    to: 1
                    duration: 700
                    easing.type: Easing.InOutCubic
                }
            }

            // At home: the curtains, which do not help.
            Shape {
                anchors.fill: parent
                visible: rootCityWatched.whereabouts === "home"
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: -1
                    fillColor: Qt.alpha(rootCityWatched.tone, 0.22)

                    PathSvg {
                        path: "M0 0H74Q66 58 34 78Q38 106 46 128H0ZM236 0H162Q170 58 202 78Q198 106 190 128H236Z"
                    }
                }
            }

            // He is warm.
            Shape {
                x: 58
                y: 36
                width: 120
                height: 92
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: rootCityWatched.lost ? 1.6 : -1
                    strokeColor: Qt.alpha(rootCityWatched.tone, 0.7)
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [3, 2.5]
                    fillColor: rootCityWatched.lost ? "transparent" : Qt.alpha(rootCityWatched.tone, 0.75)
                    fillRule: ShapePath.WindingFill

                    PathSvg {
                        path: rootCityWatched.person
                    }
                }
            }

            // At work: the screen in front of him.
            Rectangle {
                visible: rootCityWatched.whereabouts === "work"
                x: 88
                y: 104
                width: 60
                height: 30
                radius: 2
                color: rootCityWatched.dark
                border.width: 1.4
                border.color: rootCityWatched.tone
            }

            // Keeps to his head; without him it searches.
            CityCorners {
                id: reticle

                tone: rootCityWatched.tone
                property real offX: 0
                property real offY: 0

                x: 118 - width / 2 + offX
                y: 78 - height / 2 + offY
                width: 50
                height: 52

                Rectangle {
                    x: parent.width / 2 - 0.5
                    y: -8
                    width: 1
                    height: 6
                    color: rootCityWatched.tone
                }

                Rectangle {
                    x: parent.width / 2 - 0.5
                    y: parent.height + 2
                    width: 1
                    height: 6
                    color: rootCityWatched.tone
                }

                Behavior on offX {
                    NumberAnimation {
                        duration: rootCityWatched.lost ? 900 : 260
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on offY {
                    NumberAnimation {
                        duration: rootCityWatched.lost ? 900 : 260
                        easing.type: Easing.OutCubic
                    }
                }

                Timer {
                    interval: rootCityWatched.lost ? 1300 : 1700
                    repeat: true
                    running: rootCityWatched.visible
                    onTriggered: {
                        reticle.offX = (Math.random() - 0.5) * (rootCityWatched.lost ? 170 : 8);
                        reticle.offY = (Math.random() - 0.5) * (rootCityWatched.lost ? 56 : 6);
                    }
                }
            }
        }

        CityCorners {
            tone: rootCityWatched.tone
            scale: rootCityWatched.k
            transformOrigin: Item.TopLeft
            x: 3 * rootCityWatched.k
            y: 3 * rootCityWatched.k
            width: 230
            height: 122
            arm: 14
        }

        Small {
            x: 9 * rootCityWatched.k
            y: 7 * rootCityWatched.k
            text: rootCityWatched.file ? "CAM " + rootCityWatched.file.camera : ""
        }

        Small {
            anchors.right: parent.right
            anchors.rightMargin: 9 * rootCityWatched.k
            y: 7 * rootCityWatched.k
            text: rootCityWatched.lost ? "NO HEAT" : "HEAT"
        }

        Small {
            x: 9 * rootCityWatched.k
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 7 * rootCityWatched.k
            text: Qt.formatTime(rootCityWatched.clock, "HH:mm:ss")
        }

        Small {
            anchors.right: parent.right
            anchors.rightMargin: 9 * rootCityWatched.k
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 7 * rootCityWatched.k
            text: "x" + view.zoom.toFixed(1)
        }
    }

    Words {
        x: 20 * rootCityWatched.k
        y: 206 * rootCityWatched.k
        text: rootCityWatched.file ? rootCityWatched.file.where : ""
        size: 12
        opacity: 0.7
    }

    Words {
        x: 20 * rootCityWatched.k
        y: 223 * rootCityWatched.k
        text: "> " + rootCityWatched.says.slice(0, rootCityWatched.typed) + (rootCityWatched.tick ? "_" : "")
        size: 15
    }

    // Filled, and blinking when they have lost him.
    Rectangle {
        x: 20 * rootCityWatched.k
        y: 250 * rootCityWatched.k
        width: 236 * rootCityWatched.k
        height: 26 * rootCityWatched.k
        color: rootCityWatched.tone
        opacity: rootCityWatched.lost && !rootCityWatched.tick ? 0.45 : 0.9

        Words {
            anchors.centerIn: parent
            text: rootCityWatched.file ? rootCityWatched.file.foot : ""
            color: rootCityWatched.dark
            font.letterSpacing: rootCityWatched.k
        }
    }
}
