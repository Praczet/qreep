import QtQuick
import "../../components" as Components

// In the bar only while something is wrong. Click opens the card.
Components.QreepModule {
    id: rootDoctorButton

    required property QtObject controller

    readonly property QtObject dt: theme.modules.doctor
    readonly property color tone: dt.levelColor(controller.level)

    tooltipTitle: controller.problems.length === 1 ? "Something is wrong" : controller.problems.length + " things are wrong"
    tooltipContent: controller.problems.map(problem => problem.title).concat(["Click: what to do"]).join("\n")
    tooltipStyle: controller.level === "urgent" ? "error" : "warning"

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: DoctorTooltip {
        dt: rootDoctorButton.dt
        controller: rootDoctorButton.controller
    }
    border.width: 1
    border.color: Qt.rgba(tone.r, tone.g, tone.b, 0.6)

    Row {
        spacing: rootDoctorButton.dt.contentSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootDoctorButton.dt.icon
            color: rootDoctorButton.tone
            font.family: rootDoctorButton.theme.iconFontFamily
            font.pixelSize: rootDoctorButton.dt.iconPixelSize
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: String(rootDoctorButton.controller.problems.length)
            color: rootDoctorButton.tone
            font.pixelSize: rootDoctorButton.dt.countPixelSize
            font.bold: true
        }
    }
}
