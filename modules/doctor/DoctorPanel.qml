import QtQuick
import Quickshell
import Quickshell.Wayland
import "../resume" as ResumeModule

PanelWindow {
    id: rootDoctorPanel

    required property QtObject controller
    required property QtObject theme
    required property var targetScreen

    readonly property QtObject dt: theme.modules.doctor
    property int selected: 0
    property bool presented: false
    property string copiedId: ""

    screen: targetScreen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "qreep-blurred-doctor"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    ResumeModule.ResumeText {
        id: wording
    }

    Component.onCompleted: enterTimer.start()

    Timer {
        id: enterTimer

        interval: 16
        onTriggered: rootDoctorPanel.presented = true
    }

    Timer {
        id: copiedTimer

        interval: rootDoctorPanel.dt.copiedDuration
        onTriggered: rootDoctorPanel.copiedId = ""
    }

    Connections {
        target: rootDoctorPanel.controller

        function onOpenChanged() {
            rootDoctorPanel.presented = rootDoctorPanel.controller.open;
        }

        function onProblemsChanged() {
            rootDoctorPanel.selected = Math.max(0, Math.min(rootDoctorPanel.selected, rootDoctorPanel.controller.problems.length - 1));
        }
    }

    Shortcut {
        sequence: "Escape"
        onActivated: rootDoctorPanel.controller.hide()
    }

    Shortcut {
        sequences: ["Down", "Tab"]
        onActivated: rootDoctorPanel.move(1)
    }

    Shortcut {
        sequences: ["Up", "Shift+Tab"]
        onActivated: rootDoctorPanel.move(-1)
    }

    Shortcut {
        sequences: ["C", "Return", "Enter"]
        onActivated: rootDoctorPanel.copy(rootDoctorPanel.controller.problems[rootDoctorPanel.selected])
    }

    Shortcut {
        sequence: "D"
        onActivated: rootDoctorPanel.putOff("1d")
    }

    Shortcut {
        sequence: "W"
        onActivated: rootDoctorPanel.putOff("1w")
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootDoctorPanel.controller.hide()
    }

    Rectangle {
        width: Math.min(rootDoctorPanel.dt.cardWidth, rootDoctorPanel.width - rootDoctorPanel.dt.cardMargin * 2)
        height: Math.min(content.implicitHeight + rootDoctorPanel.dt.padding * 2, rootDoctorPanel.height - rootDoctorPanel.dt.cardMargin * 2)
        anchors.centerIn: parent
        radius: rootDoctorPanel.dt.radius
        color: rootDoctorPanel.dt.cardColor
        border.width: 1
        border.color: rootDoctorPanel.dt.borderColor
        opacity: rootDoctorPanel.presented ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: rootDoctorPanel.dt.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        // A click on the card's edge is not a click beside it.
        MouseArea {
            anchors.fill: parent
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: rootDoctorPanel.dt.padding
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: content

                width: parent.width
                spacing: rootDoctorPanel.dt.gap

                Item {
                    width: parent.width
                    height: title.implicitHeight

                    Text {
                        id: title

                        text: rootDoctorPanel.heading()
                        color: rootDoctorPanel.dt.textColor
                        font.pixelSize: rootDoctorPanel.dt.titlePixelSize
                        font.weight: Font.DemiBold
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: rootDoctorPanel.controller.checking ? "Checking…" : rootDoctorPanel.controller.problems.length === 0 ? "Esc closes" : "C copy · D tomorrow · W next week · Esc"
                        color: rootDoctorPanel.dt.dimColor
                        font.pixelSize: rootDoctorPanel.dt.metaPixelSize
                    }
                }

                Repeater {
                    model: rootDoctorPanel.controller.problems

                    Rectangle {
                        id: row

                        required property var modelData
                        required property int index

                        width: content.width
                        height: rowColumn.implicitHeight + rootDoctorPanel.dt.rowPadding * 2
                        radius: rootDoctorPanel.dt.rowRadius
                        color: index === rootDoctorPanel.selected ? rootDoctorPanel.dt.selectedColor : "transparent"

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: rootDoctorPanel.selected = row.index
                        }

                        Column {
                            id: rowColumn

                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: rootDoctorPanel.dt.rowPadding
                            }
                            spacing: rootDoctorPanel.dt.lineSpacing

                            Item {
                                width: parent.width
                                height: name.implicitHeight

                                Text {
                                    id: name

                                    width: parent.width - since.width - rootDoctorPanel.dt.gap
                                    text: row.modelData.title
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: rootDoctorPanel.dt.levelColor(row.modelData.level)
                                    font.pixelSize: rootDoctorPanel.dt.namePixelSize
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    id: since

                                    anchors.right: parent.right
                                    anchors.baseline: name.baseline
                                    text: "noticed " + wording.ago(rootDoctorPanel.controller.checkedAt - row.modelData.since)
                                    color: rootDoctorPanel.dt.dimColor
                                    font.pixelSize: rootDoctorPanel.dt.metaPixelSize
                                }
                            }

                            Text {
                                width: parent.width
                                text: row.modelData.detail
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                color: rootDoctorPanel.dt.textColor
                                font.pixelSize: rootDoctorPanel.dt.bodyPixelSize
                            }

                            Rectangle {
                                visible: row.modelData.command.length > 0
                                width: parent.width
                                height: command.implicitHeight + 12
                                radius: 6
                                color: rootDoctorPanel.dt.commandColor

                                Text {
                                    id: command

                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                        margins: 8
                                    }
                                    text: row.modelData.command
                                    textFormat: Text.PlainText
                                    wrapMode: Text.WrapAnywhere
                                    color: rootDoctorPanel.dt.textColor
                                    font.family: "monospace"
                                    font.pixelSize: rootDoctorPanel.dt.metaPixelSize
                                }
                            }

                            Row {
                                spacing: 8

                                DoctorAction {
                                    visible: row.modelData.command.length > 0
                                    dt: rootDoctorPanel.dt
                                    text: rootDoctorPanel.copiedId === row.modelData.id ? "Copied" : "Copy command"
                                    onClicked: rootDoctorPanel.copy(row.modelData)
                                }

                                DoctorAction {
                                    dt: rootDoctorPanel.dt
                                    text: "Tomorrow"
                                    onClicked: rootDoctorPanel.controller.later(row.modelData.id, "1d")
                                }

                                DoctorAction {
                                    dt: rootDoctorPanel.dt
                                    text: "Next week"
                                    onClicked: rootDoctorPanel.controller.later(row.modelData.id, "1w")
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: text.length > 0
                    width: parent.width
                    text: rootDoctorPanel.footer()
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: rootDoctorPanel.controller.failure.length > 0 ? rootDoctorPanel.dt.urgentColor : rootDoctorPanel.dt.dimColor
                    font.pixelSize: rootDoctorPanel.dt.metaPixelSize
                }
            }
        }
    }

    function heading() {
        if (controller.problems.length > 0)
            return "What is wrong";
        if (controller.skipped.length > 0 || controller.failure.length > 0)
            return "Nothing found, but not everything could be checked";
        return "Nothing is wrong";
    }

    function footer() {
        const lines = [];

        if (controller.failure.length > 0)
            lines.push("The check itself failed: " + controller.failure);
        if (controller.putOff > 0)
            lines.push(controller.putOff + (controller.putOff === 1 ? " problem" : " problems") + " put off until later.");
        for (const skip of controller.skipped)
            lines.push(skip.check.charAt(0).toUpperCase() + skip.check.slice(1) + ": " + skip.reason);
        return lines.join("\n");
    }

    function move(step) {
        const count = controller.problems.length;

        if (count > 0)
            selected = (selected + step + count) % count;
    }

    function copy(problem) {
        if (!problem || problem.command.length === 0)
            return;

        Quickshell.clipboardText = problem.command;
        copiedId = problem.id;
        copiedTimer.restart();
    }

    function putOff(time) {
        const problem = controller.problems[selected];

        if (problem)
            controller.later(problem.id, time);
    }
}
