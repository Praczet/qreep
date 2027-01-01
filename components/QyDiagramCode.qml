import QtQuick

// The words of a diagram, beside it. The line of the element you are at is marked. `st` needs
// codeFamily, codePixelSize, textColor, dimColor, accentColor, paneColor and paneRimColor.
Rectangle {
    id: rootQyDiagramCode

    required property QtObject st
    property string code: ""
    property int line: -1
    property bool shown: false
    readonly property var lines: code.split("\n")
    property real most: 560
    readonly property int rowHeight: Math.round(st.codePixelSize * 1.64)
    // All of it, without scrolling.
    readonly property real tall: lines.length * rowHeight + 30

    // As wide as the code, up to `most`.
    width: Math.min(most, ruler.advanceWidth * Math.max(12, ...lines.map(one => one.length)) + 44)
    height: tall
    radius: 16
    color: st.paneColor
    border.width: 1
    border.color: st.paneRimColor
    opacity: shown ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation { duration: 260 }
    }

    TextMetrics {
        id: ruler

        font.family: rootQyDiagramCode.st.codeFamily
        font.pixelSize: rootQyDiagramCode.st.codePixelSize
        text: "0"
    }

    Flickable {
        id: roll

        anchors.fill: parent
        anchors.margins: 15
        contentWidth: paper.width
        contentHeight: paper.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Behavior on contentY {
            enabled: !roll.moving
            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
        }

        Column {
            id: paper

            Repeater {
                model: rootQyDiagramCode.lines

                Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool marked: index === rootQyDiagramCode.line

                    width: Math.max(roll.width, row.implicitWidth + 14)
                    height: rootQyDiagramCode.rowHeight
                    radius: 6
                    color: marked ? Qt.alpha(rootQyDiagramCode.st.accentColor, 0.18) : "transparent"

                    Text {
                        id: row

                        x: 7
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: parent.modelData
                        color: parent.marked ? rootQyDiagramCode.st.textColor : rootQyDiagramCode.st.dimColor
                        font.family: rootQyDiagramCode.st.codeFamily
                        font.pixelSize: rootQyDiagramCode.st.codePixelSize
                        // No ligatures: "->" must look like what you have to type.
                        font.features: ({ calt: 0, liga: 0 })
                    }
                }
            }
        }
    }

    // The marked line is always in sight.
    onLineChanged: {
        const top = line * rowHeight;

        if (line >= 0 && (top < roll.contentY || top + rowHeight > roll.contentY + roll.height))
            roll.contentY = Math.max(0, Math.min(roll.contentHeight - roll.height, top - roll.height / 2));
    }
}
