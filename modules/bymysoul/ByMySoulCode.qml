import QtQuick

// The words of the diagram, beside it. The line of the element you are at is marked.
Rectangle {
    id: rootByMySoulCode

    required property QtObject st
    property string code: ""
    property int line: -1
    property bool shown: false
    readonly property var lines: code.split("\n")
    property real most: 560

    // As wide as the code, up to `most`.
    width: Math.min(most, ruler.advanceWidth * Math.max(12, ...lines.map(one => one.length)) + 44)
    height: Math.min(parent.height - st.headRoom * 2, lines.length * st.codeRowHeight + 30)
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

        font.family: rootByMySoulCode.st.codeFamily
        font.pixelSize: rootByMySoulCode.st.codePixelSize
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
                model: rootByMySoulCode.lines

                Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool marked: index === rootByMySoulCode.line

                    width: Math.max(roll.width, row.implicitWidth + 14)
                    height: rootByMySoulCode.st.codeRowHeight
                    radius: 6
                    color: marked ? Qt.alpha(rootByMySoulCode.st.accentColor, 0.18) : "transparent"

                    Text {
                        id: row

                        x: 7
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: parent.modelData
                        color: parent.marked ? rootByMySoulCode.st.textColor : rootByMySoulCode.st.dimColor
                        font.family: rootByMySoulCode.st.codeFamily
                        font.pixelSize: rootByMySoulCode.st.codePixelSize
                    }
                }
            }
        }
    }

    // The marked line is always in sight.
    onLineChanged: {
        const top = line * st.codeRowHeight;

        if (line >= 0 && (top < roll.contentY || top + st.codeRowHeight > roll.contentY + roll.height))
            roll.contentY = Math.max(0, Math.min(roll.contentHeight - roll.height, top - roll.height / 2));
    }
}
