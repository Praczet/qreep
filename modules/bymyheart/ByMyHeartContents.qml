import QtQuick
import QtQuick.Shapes

// `t`: the headings of a file as the stations of one rail line. It is the wave below the text that
// stands up, and lies down again when you leave. It swings out for the deeper headings, and it is
// solid up to where you are. There is no pane: the text leaves it the page.
// It holds the keyboard while it is open, and gives it back.
Item {
    id: rootByMyHeartContents

    required property QtObject st
    required property QtObject cues
    property var text: null
    // The ByMyHeartWave it grows out of, and where that is.
    required property Item wave
    property point shore: Qt.point(0, 0)

    property bool opened: false
    property real presence: opened ? 1 : 0
    readonly property bool showing: presence > 0
    property Item before: null
    property int chosen: 0
    property var stations: []
    readonly property var stops: cues.stops(stations, st.stationGaps, st.trackGap)
    readonly property real travelled: cues.travelled(stations, wave.at, wave.count)
    readonly property real tall: stops.length > 0 ? stops[stops.length - 1].y : 0
    readonly property real widest: stops.reduce((most, stop, at) => Math.max(most, stop.x + (names.itemAt(at)?.width ?? 0)), 0)
    signal picked(int passage, int step)

    visible: opened || showing
    enabled: opened

    Behavior on presence {
        NumberAnimation {
            duration: rootByMyHeartContents.opened ? 820 : 620
            easing.type: Easing.InOutSine
        }
    }

    function open() {
        if (opened || !text)
            return;
        before = Window.activeFocusItem;
        stations = cues.contents(text);
        shore = wave.mapToItem(rootByMyHeartContents, 0, 0);
        chosen = Math.floor(travelled);
        opened = true;
        forceActiveFocus();
    }

    function close() {
        if (!opened)
            return;
        shore = wave.mapToItem(rootByMyHeartContents, 0, 0);
        opened = false;
        focus = false;
        if (before)
            before.forceActiveFocus();
        before = null;
    }

    function go(at) {
        const station = stations[at];

        close();
        picked(station.passage, station.step);
    }

    function raised(place) {
        return cues.raised(presence, place, stations.length);
    }

    // A place of the line, on its way between the wave and the rail.
    function spot(place) {
        const up = raised(place);
        const end = cues.onRail(stops, place);

        if (up === 1)
            return end;
        const start = wave.spot(cues.passageAt(stations, place, wave.count));
        return Qt.point((start.x + shore.x - line.x) * (1 - up) + end.x * up, (start.y + shore.y - line.y) * (1 - up) + end.y * up);
    }

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }

    function move(step) {
        chosen = Math.max(0, Math.min(stations.length - 1, chosen + step));
    }

    Keys.onPressed: event => {
        const step = { [Qt.Key_Up]: -1, [Qt.Key_K]: -1, [Qt.Key_Backtab]: -1, [Qt.Key_Down]: 1, [Qt.Key_J]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Home]: -stations.length, [Qt.Key_End]: stations.length }[event.key];

        event.accepted = true;
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_T)
            close();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
            go(chosen);
        else if (step !== undefined)
            move(step);
        else if (event.key === Qt.Key_Left || event.key === Qt.Key_H)
            chosen = cues.mainStation(stations, chosen, -1);
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_L)
            chosen = cues.mainStation(stations, chosen, 1);
    }

    // Beside the names: back to the text.
    MouseArea {
        property real turned: 0

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onClicked: rootByMyHeartContents.close()
        onWheel: wheel => {
            turned += wheel.angleDelta.y;
            if (Math.abs(turned) >= 120) {
                rootByMyHeartContents.move(-Math.sign(turned));
                turned = 0;
            }
        }
    }

    Item {
        id: line

        readonly property real room: rootByMyHeartContents.height - 200
        readonly property real chosenY: rootByMyHeartContents.stops[rootByMyHeartContents.chosen]?.y ?? 0

        x: Math.max(60, (rootByMyHeartContents.width - rootByMyHeartContents.widest - 40) / 2)
        // A short line stands in the middle; a long one goes along with you.
        y: rootByMyHeartContents.tall <= room ? (rootByMyHeartContents.height - rootByMyHeartContents.tall) / 2 : Math.min(100, Math.max(rootByMyHeartContents.height - 100 - rootByMyHeartContents.tall, rootByMyHeartContents.height / 2 - chosenY))

        Behavior on y {
            enabled: rootByMyHeartContents.presence === 1
            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
        }

        Shape {
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 2 + rootByMyHeartContents.presence
                strokeColor: rootByMyHeartContents.st.gapColor
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathPolyline {
                    path: rootByMyHeartContents.cues.rail(rootByMyHeartContents.stations.length, Infinity, rootByMyHeartContents.spot)
                }
            }

            ShapePath {
                strokeWidth: 2 + 1.5 * rootByMyHeartContents.presence
                strokeColor: rootByMyHeartContents.st.accentColor
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathPolyline {
                    path: rootByMyHeartContents.cues.rail(rootByMyHeartContents.stations.length, rootByMyHeartContents.travelled, rootByMyHeartContents.spot)
                }
            }
        }

        // Where you are, also between two stations.
        Rectangle {
            readonly property point spot: rootByMyHeartContents.spot(rootByMyHeartContents.travelled)

            visible: rootByMyHeartContents.stops.length > 0
            x: spot.x - width / 2
            y: spot.y - height / 2
            width: 30
            height: 30
            radius: 15
            color: Qt.alpha(rootByMyHeartContents.st.accentColor, 0.22 * rootByMyHeartContents.presence)

            Rectangle {
                anchors.centerIn: parent
                width: 16 - 6 * rootByMyHeartContents.presence
                height: width
                radius: width / 2
                color: rootByMyHeartContents.st.accentColor
            }
        }

        Repeater {
            id: names

            model: rootByMyHeartContents.stops

            Item {
                id: stop

                required property var modelData
                required property int index
                readonly property var station: rootByMyHeartContents.stations[index] || ({ text: "", track: 0 })
                readonly property bool chosen: rootByMyHeartContents.chosen === index
                readonly property bool passed: index <= rootByMyHeartContents.travelled
                readonly property real up: rootByMyHeartContents.raised(index)
                readonly property point spot: rootByMyHeartContents.spot(index)
                // The wave has a dot for it already: one for a passage, whatever starts there.
                readonly property bool marked: index > 0 && (index === 1 || rootByMyHeartContents.stations[index - 1]?.passage !== station.passage) && (rootByMyHeartContents.wave.marks || []).includes(station.passage)
                readonly property int size: station.track === 0 ? 17 : 12

                x: spot.x
                y: spot.y
                width: name.x + name.width
                Rectangle {
                    x: -width / 2
                    y: -height / 2
                    readonly property real more: stop.chosen ? 7 : mouse.containsMouse ? 3 : 0
                    property real extra: more

                    width: (stop.marked ? 8 : 0) * (1 - stop.up) + (stop.size + extra) * stop.up
                    height: width
                    radius: width / 2
                    color: stop.passed ? rootByMyHeartContents.st.accentColor : rootByMyHeartContents.mix(rootByMyHeartContents.st.faintColor, rootByMyHeartContents.st.boxColor, stop.up)
                    // It hides the line behind it, once it is a ring.
                    border.width: 2.5 * stop.up
                    border.color: stop.passed || stop.chosen ? rootByMyHeartContents.st.accentColor : rootByMyHeartContents.st.stationColor

                    Behavior on extra {
                        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                    }
                }

                Text {
                    id: name

                    x: 34 + (stop.chosen ? 8 : 0)
                    y: -height / 2
                    width: Math.min(implicitWidth, rootByMyHeartContents.st.stationWidth)
                    opacity: Math.max(0, stop.up * 2.5 - 1.5)
                    text: stop.station.text
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: stop.chosen ? rootByMyHeartContents.st.accentColor : stop.station.track === 0 ? rootByMyHeartContents.st.textColor : rootByMyHeartContents.st.dimColor
                    font.pixelSize: rootByMyHeartContents.st.stationPixelSizes[Math.min(stop.station.track, 2)]
                    font.weight: Font.Light

                    Behavior on x {
                        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                    }
                }

                MouseArea {
                    id: mouse

                    x: -22
                    y: -rootByMyHeartContents.st.stationGaps[1] / 2
                    width: parent.width + 40
                    height: rootByMyHeartContents.st.stationGaps[1]
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootByMyHeartContents.go(stop.index)
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 26
        opacity: rootByMyHeartContents.presence
        text: rootByMyHeartContents.stations.length < 2 ? "this file has no headings  ·  t or esc  back" : "↑ ↓  from station to station  ·  enter  go there  ·  t or esc  back"
        textFormat: Text.PlainText
        color: rootByMyHeartContents.st.faintColor
        font.pixelSize: 13
    }
}
