import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: rootQuestLogPicker

    required property QtObject theme
    required property var projects
    required property var openIds
    required property string problem

    signal closeRequested
    signal projectToggled(string projectId)

    implicitWidth: Math.min(380, screen?.width ?? 380)
    implicitHeight: Math.min(layout.implicitHeight + 28, (screen?.height ?? 600) - 24, 530)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "qreep-questlog-picker"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: rootQuestLogPicker.theme.surface
        border.color: rootQuestLogPicker.theme.outline

        ColumnLayout {
            id: layout

            anchors.fill: parent
            anchors.margins: 14
            spacing: 10
            focus: true
            Keys.onEscapePressed: rootQuestLogPicker.closeRequested()

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "QuestLog projects"
                    color: rootQuestLogPicker.theme.on_surface
                    font.pixelSize: 18
                    font.bold: true
                }
                QuestLogButton {
                    theme: rootQuestLogPicker.theme
                    text: "Done"
                    onClicked: rootQuestLogPicker.closeRequested()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: rootQuestLogPicker.problem !== "" || rootQuestLogPicker.projects.length === 0
                text: rootQuestLogPicker.problem || "Add a project in Places to preview its QuestLog."
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: rootQuestLogPicker.theme.on_surface
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: contentHeight
                clip: true
                spacing: 5
                model: rootQuestLogPicker.projects

                delegate: QuestLogButton {
                    required property var modelData
                    width: ListView.view.width
                    theme: rootQuestLogPicker.theme
                    selected: rootQuestLogPicker.openIds.includes(modelData.id)
                    text: (selected ? "✓  " : "+  ") + modelData.name
                    Accessible.description: modelData.displayPath ?? ""
                    onClicked: rootQuestLogPicker.projectToggled(modelData.id)
                }
            }
        }
    }
}
