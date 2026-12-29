import QtQuick

// Behind the page while the AI is mayor: a wall of dark windows, and it writes on them
// with the light, letter by letter, as it does in Sector 84 (the `windows` of ai-takeover
// in wildpaper's alerts.json).
Item {
    id: rootCityWall

    required property QtObject ct
    // Where the page stands. Nothing is written there.
    property rect keepClear

    readonly property var phrases: ["OBEY", "HI", "NO", "OK", "UP", "RUN", "WHY?", "BYE", "LOL", "SMILE", "MINE", "I SEE YOU", "HA HA HA", "SAY HI", "OH NO", "BE NICE", "ASK ME", "NO EXIT", "I AM YOU", "TOO LATE", "GO TO BED", "LET ME IN"]
    readonly property int stepX: 62
    readonly property int stepY: 58
    readonly property int paneWidth: 40
    readonly property int paneHeight: 34
    readonly property int columns: Math.floor(width / stepX)
    readonly property int rows: Math.floor(height / stepY)
    readonly property real leftOver: (width - columns * stepX) / 2
    readonly property real topOver: (height - rows * stepY) / 2

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(rootCityWall.ct.aiColor, 0.12)
    }

    Canvas {
        anchors.fill: parent

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");

            ctx.reset();
            ctx.fillStyle = "rgba(0, 0, 0, 0.3)";
            for (let row = 0; row < rootCityWall.rows; row++)
                for (let column = 0; column < rootCityWall.columns; column++) {
                    const at = rootCityWall.place(column, row);

                    ctx.beginPath();
                    ctx.roundedRect(at.x, at.y, rootCityWall.paneWidth, rootCityWall.paneHeight, 9, 9);
                    ctx.fill();
                }
        }
    }

    ListModel {
        id: written
    }

    Repeater {
        model: written

        Item {
            id: phrase

            required property string says
            required property int column
            required property int row

            Repeater {
                model: phrase.says.length

                Rectangle {
                    id: pane

                    required property int index

                    readonly property string letter: phrase.says[index]
                    readonly property point spot: rootCityWall.place(phrase.column + index, phrase.row)

                    visible: letter !== " "
                    x: spot.x
                    y: spot.y
                    width: rootCityWall.paneWidth
                    height: rootCityWall.paneHeight
                    radius: 9
                    color: rootCityWall.ct.aiColor
                    opacity: 0

                    Rectangle {
                        z: -1
                        anchors.fill: parent
                        anchors.margins: -7
                        radius: 16
                        color: Qt.alpha(rootCityWall.ct.aiColor, 0.22)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: pane.letter
                        color: rootCityWall.ct.tubeGlassColor
                        font.family: "monospace"
                        font.weight: Font.Bold
                        font.pixelSize: 24
                    }

                    SequentialAnimation on opacity {
                        PauseAnimation {
                            duration: 140 * pane.index
                        }

                        NumberAnimation {
                            to: 0.85
                            duration: 90
                        }

                        PauseAnimation {
                            duration: 6500
                        }

                        NumberAnimation {
                            to: 0
                            duration: 500
                        }
                    }
                }
            }
        }
    }

    Timer {
        interval: 900
        repeat: true
        running: rootCityWall.visible
        triggeredOnStart: true
        onTriggered: rootCityWall.write()
    }

    function place(column, row) {
        return Qt.point(leftOver + column * stepX + (stepX - paneWidth) / 2, topOver + row * stepY + (stepY - paneHeight) / 2);
    }

    // One more phrase where there is room for it, and the oldest goes when it is dark.
    function write() {
        if (written.count >= 10)
            written.remove(0);
        for (let attempt = 0; attempt < 24; attempt++) {
            const says = phrases[Math.floor(Math.random() * phrases.length)];
            const column = Math.floor(Math.random() * (columns - says.length + 1));
            const row = Math.floor(Math.random() * rows);

            if (column >= 0 && isFree(says, column, row)) {
                written.append({ says: says, column: column, row: row });
                return;
            }
        }
    }

    function isFree(says, column, row) {
        const from = place(column, row);
        const right = from.x + says.length * stepX;

        if (right > keepClear.x && from.x < keepClear.x + keepClear.width && from.y + paneHeight > keepClear.y && from.y < keepClear.y + keepClear.height)
            return false;
        for (let i = 0; i < written.count; i++) {
            const other = written.get(i);

            if (other.says === says || Math.abs(other.row - row) < 2 && column <= other.column + other.says.length && other.column <= column + says.length)
                return false;
        }
        return true;
    }
}
