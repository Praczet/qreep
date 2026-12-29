import QtQuick

// The whole text as one wave: a dot for every passage, solid up to where you are.
Item {
    id: rootByMyHeartWave

    required property QtObject st
    required property QtObject cues
    property int count: 0
    property int current: 0
    // Only these get a dot, and the one you are at. Null: every one.
    property var marks: null
    property real reveal: 1
    property real at: current

    signal picked(int index)

    implicitWidth: st.waveWidth
    implicitHeight: st.waveHeight

    Behavior on at {
        NumberAnimation {
            duration: 520
            easing.type: Easing.InOutSine
        }
    }

    onAtChanged: canvas.requestPaint()
    onRevealChanged: canvas.requestPaint()
    onCountChanged: canvas.requestPaint()

    function spot(place) {
        // A long file keeps the calm curve of a short text.
        const bends = marks === null ? count : Math.min(count, 9);
        const point = cues.wavePoint(count > 1 ? place * (bends - 1) / (count - 1) : 0, bends);

        return Qt.point(14 + point.x * (width - 28), 12 + point.y * (height - 24));
    }

    Canvas {
        id: canvas

        anchors.fill: parent

        onPaint: {
            const context = getContext("2d");

            context.clearRect(0, 0, width, height);
            if (rootByMyHeartWave.count < 2)
                return;
            context.lineCap = "round";
            context.lineWidth = 2;
            line(context, (rootByMyHeartWave.count - 1) * rootByMyHeartWave.reveal, rootByMyHeartWave.st.gapColor);
            line(context, Math.min(rootByMyHeartWave.at, (rootByMyHeartWave.count - 1) * rootByMyHeartWave.reveal), rootByMyHeartWave.st.accentColor);
        }

        function line(context, end, colour) {
            context.strokeStyle = colour;
            context.beginPath();
            for (let place = 0; place < end + 0.05; place += 0.05) {
                const point = rootByMyHeartWave.spot(Math.min(place, end));
                if (place === 0)
                    context.moveTo(point.x, point.y);
                else
                    context.lineTo(point.x, point.y);
            }
            context.stroke();
        }
    }

    Repeater {
        model: rootByMyHeartWave.count

        Rectangle {
            id: dot

            required property int index
            readonly property real nearness: Math.max(0, 1 - Math.abs(index - rootByMyHeartWave.at))
            readonly property point place: rootByMyHeartWave.width > 0 ? rootByMyHeartWave.spot(index) : Qt.point(0, 0)

            visible: rootByMyHeartWave.marks === null || nearness > 0 || rootByMyHeartWave.marks.includes(index)
            x: place.x - width / 2
            y: place.y - height / 2
            width: 8 + 8 * nearness + (dotMouse.containsMouse ? 3 : 0)
            height: width
            radius: width / 2
            opacity: rootByMyHeartWave.reveal
            color: index <= rootByMyHeartWave.at + 0.01 ? rootByMyHeartWave.st.accentColor : rootByMyHeartWave.st.faintColor

            MouseArea {
                id: dotMouse

                anchors.centerIn: parent
                width: 34
                height: 34
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rootByMyHeartWave.picked(dot.index)
            }
        }
    }
}
