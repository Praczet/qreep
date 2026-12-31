import QtQuick

// What is still to do, as one wide card under the projects: todos that have a day hang on
// a line (ResumeLine), the others stand under it as a list, newest first.
// No Quickshell imports, so it can be drawn offscreen.
Rectangle {
    id: rootResumeTodos

    required property QtObject rt
    // [{ text, file, where, tone }] from ResumeText.todo().
    property var todos: []
    // The same, for the line. `selected` counts through these first.
    property var notes: []
    property bool running: false
    // How many more there are than the ones shown.
    property int more: 0
    property string problem: ""
    property string iconFont: ""
    // The chosen line, -1 when the choice is on a project.
    property int selected: -1

    signal chosen(int index)
    signal opened(int index)

    implicitHeight: content.height + rt.cardPadding * 2
    radius: rt.radius
    // Glass: a breath of light from above, clearer towards the bottom.
    gradient: Gradient {
        GradientStop {
            position: 0
            color: rootResumeTodos.rt.glassTopColor
        }

        GradientStop {
            position: 1
            color: rootResumeTodos.rt.glassBottomColor
        }
    }
    border.width: 1
    border.color: selected >= 0 ? rt.selectedBorderColor : rt.borderColor

    Behavior on border.color {
        ColorAnimation {
            duration: rootResumeTodos.rt.selectDuration
        }
    }

    // A click beside a line is not a click beside the page.
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: content

        x: rootResumeTodos.rt.cardPadding
        y: rootResumeTodos.rt.cardPadding
        width: parent.width - rootResumeTodos.rt.cardPadding * 2
        spacing: 4

        Text {
            text: "To do"
            bottomPadding: 6
            color: rootResumeTodos.selected >= 0 ? rootResumeTodos.rt.accentColor : rootResumeTodos.rt.textColor
            font.pixelSize: rootResumeTodos.rt.namePixelSize
            font.weight: Font.Light
        }

        Text {
            visible: rootResumeTodos.problem.length > 0
            width: parent.width
            text: rootResumeTodos.problem
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: rootResumeTodos.rt.errorColor
            font.pixelSize: rootResumeTodos.rt.bodyPixelSize
        }

        ResumeLine {
            visible: rootResumeTodos.notes.length > 0
            width: parent.width
            height: implicitHeight
            rt: rootResumeTodos.rt
            notes: rootResumeTodos.notes
            iconFont: rootResumeTodos.iconFont
            running: rootResumeTodos.running && visible
            selected: rootResumeTodos.selected < rootResumeTodos.notes.length ? rootResumeTodos.selected : -1
            onChosen: index => rootResumeTodos.chosen(index)
            onOpened: index => rootResumeTodos.opened(index)
        }

        Repeater {
            model: rootResumeTodos.todos

            Item {
                id: line

                required property var modelData
                required property int index

                readonly property bool current: index + rootResumeTodos.notes.length === rootResumeTodos.selected

                width: content.width
                height: rootResumeTodos.rt.todoHeight

                Text {
                    id: box

                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    text: "󰄱"
                    color: line.current ? rootResumeTodos.rt.accentColor : rootResumeTodos.rt.dimColor
                    font.family: rootResumeTodos.iconFont
                    font.pixelSize: rootResumeTodos.rt.leadPixelSize
                }

                Text {
                    anchors.left: box.right
                    anchors.right: where.left
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.modelData.text
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: line.current ? rootResumeTodos.rt.accentColor : rootResumeTodos.rt.textColor
                    font.pixelSize: rootResumeTodos.rt.leadPixelSize
                }

                Text {
                    id: where

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, line.width / 2.5)
                    text: (line.modelData.file.length > 0 ? "󰈙  " + line.modelData.file + "  ·  " : "") + line.modelData.where
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: rootResumeTodos.rt.dimColor
                    font.pixelSize: rootResumeTodos.rt.metaPixelSize
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: rootResumeTodos.chosen(rootResumeTodos.notes.length + line.index)
                    onClicked: rootResumeTodos.opened(rootResumeTodos.notes.length + line.index)
                }
            }
        }

        Text {
            visible: rootResumeTodos.more > 0
            topPadding: 4
            text: "and " + rootResumeTodos.more + " more: kip list todo"
            color: rootResumeTodos.rt.dimColor
            font.pixelSize: rootResumeTodos.rt.metaPixelSize
        }
    }
}
