import QtQuick

// The ring of a task: empty for "todo", with a dot for "doing", full for "done", crossed out for
// "canceled".
Rectangle {
    id: rootQyTask

    property string task: "todo"
    property color tone: "white"
    property int size: 11

    width: size
    height: size
    radius: (size + 1) / 2
    color: task === "done" ? tone : "transparent"
    border.width: size > 12 ? 2 : 1.5
    border.color: tone
    opacity: task === "canceled" ? 0.6 : 1

    Rectangle {
        visible: rootQyTask.task === "doing" || rootQyTask.task === "canceled"
        anchors.centerIn: parent
        width: rootQyTask.task === "doing" ? Math.round(rootQyTask.size * 0.45) : rootQyTask.size + 4
        height: rootQyTask.task === "doing" ? width : 1.5
        radius: (height + 1) / 2
        color: rootQyTask.tone
    }
}
