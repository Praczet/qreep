import QtQuick
import "../../components" as Components

// "Where was I?" in the bar: the thread, and a badge with how many todos are for today or
// late. Red when one is late. Click opens the page.
Components.QreepModule {
    id: rootResumeButton

    required property QtObject controller

    readonly property QtObject rt: theme.modules.resume
    readonly property var due: controller.reminder.due
    readonly property bool late: due.some(item => item.days < 0)

    tooltipTitle: "Where was I?"

    readonly property Component tooltipBody: ResumeTooltip {
        rt: rootResumeButton.rt
        reminder: rootResumeButton.controller.reminder
    }

    // You may have just ticked one off in Logseq.
    onHoveredChanged: {
        if (hovered)
            controller.reminder.check();
    }

    Row {
        spacing: 8

        ResumeStrand {
            anchors.verticalCenter: parent.verticalCenter
            rt: rootResumeButton.rt
            due: rootResumeButton.due
            running: rootResumeButton.hovered
        }

        Rectangle {
            id: badge

            anchors.verticalCenter: parent.verticalCenter
            visible: rootResumeButton.due.length > 0
            width: Math.max(height, count.implicitWidth + 10)
            height: 18
            radius: 9
            color: rootResumeButton.late ? rootResumeButton.rt.errorColor : rootResumeButton.rt.waitingColor

            Text {
                id: count

                anchors.centerIn: parent
                text: rootResumeButton.due.length
                color: rootResumeButton.rt.badgeTextColor
                font.pixelSize: rootResumeButton.rt.bodyPixelSize - 1
                font.bold: true

                // A new number arrives with a small bounce.
                onTextChanged: bounce.restart()
            }

            SequentialAnimation {
                id: bounce

                NumberAnimation {
                    target: badge
                    property: "scale"
                    to: 1.3
                    duration: 140
                    easing.type: Easing.OutCubic
                }

                NumberAnimation {
                    target: badge
                    property: "scale"
                    to: 1
                    duration: 320
                    easing.type: Easing.OutBack
                }
            }
        }
    }
}
