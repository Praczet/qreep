import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: rootResumePanel

    required property QtObject controller
    required property QtObject theme
    required property var targetScreen

    readonly property QtObject rt: theme.modules.resume
    readonly property bool greeting: controller.greeting
    property int selected: 0
    property bool presented: false

    screen: targetScreen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // A greeting must not eat your clicks or keys; only the card takes the mouse.
    mask: greeting ? cardRegion : null

    WlrLayershell.namespace: "qreep-blurred-resume"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: greeting ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

    Region {
        id: cardRegion

        item: card
    }

    ResumeText {
        id: wording
    }

    Component.onCompleted: enterTimer.start()

    Timer {
        id: enterTimer

        interval: 16
        onTriggered: rootResumePanel.presented = true
    }

    Connections {
        target: rootResumePanel.controller

        function onOpenChanged() {
            rootResumePanel.presented = rootResumePanel.controller.open;
        }
    }

    Shortcut {
        sequence: "Escape"
        onActivated: rootResumePanel.controller.hide()
    }

    Shortcut {
        sequences: ["Down", "Tab"]
        onActivated: rootResumePanel.move(1)
    }

    Shortcut {
        sequences: ["Up", "Shift+Tab"]
        onActivated: rootResumePanel.move(-1)
    }

    Shortcut {
        sequences: ["Return", "Enter"]
        onActivated: rootResumePanel.choose(rootResumePanel.selected)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootResumePanel.controller.hide()
    }

    Rectangle {
        id: card

        width: Math.min(rootResumePanel.rt.cardWidth, rootResumePanel.width - rootResumePanel.rt.cardMargin * 2)
        height: content.implicitHeight + rootResumePanel.rt.padding * 2
        anchors.centerIn: parent
        radius: rootResumePanel.rt.radius
        color: rootResumePanel.rt.cardColor
        border.width: 1
        border.color: rootResumePanel.rt.borderColor
        opacity: rootResumePanel.presented ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: rootResumePanel.rt.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        // A click on the card's edge is not a click beside it.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootResumePanel.rt.padding
            }
            spacing: rootResumePanel.rt.gap

            Item {
                width: parent.width
                height: title.implicitHeight

                Text {
                    id: title

                    text: rootResumePanel.greeting ? "Welcome back. You were here:" : "Where was I?"
                    color: rootResumePanel.rt.textColor
                    font.pixelSize: rootResumePanel.rt.titlePixelSize
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootResumePanel.greeting ? "✕" : "Enter opens · Esc closes"
                    color: rootResumePanel.rt.dimColor
                    font.pixelSize: rootResumePanel.rt.metaPixelSize

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        enabled: rootResumePanel.greeting
                        cursorShape: Qt.PointingHandCursor
                        onClicked: rootResumePanel.controller.hide()
                    }
                }
            }

            Repeater {
                model: rootResumePanel.controller.errors

                Text {
                    required property var modelData

                    width: content.width
                    text: "󰅚  " + modelData.title + ": " + modelData.message
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: rootResumePanel.rt.errorColor
                    font.pixelSize: rootResumePanel.rt.bodyPixelSize
                }
            }

            Text {
                visible: text.length > 0
                width: parent.width
                text: rootResumePanel.controller.problem.length > 0 ? rootResumePanel.controller.problem : rootResumePanel.controller.projects.length === 0 ? "No git project in ~/.config/qreep/places.json has work of yours in it." : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: rootResumePanel.rt.errorColor
                font.pixelSize: rootResumePanel.rt.bodyPixelSize
            }

            Repeater {
                model: rootResumePanel.controller.projects

                Rectangle {
                    id: projectCard

                    required property var modelData
                    required property int index
                    readonly property bool current: index === rootResumePanel.selected

                    width: content.width
                    height: projectColumn.implicitHeight + rootResumePanel.rt.rowPadding * 2
                    radius: rootResumePanel.rt.rowRadius
                    color: current ? rootResumePanel.rt.selectedColor : "transparent"
                    border.width: current ? 1 : 0
                    border.color: rootResumePanel.rt.selectedBorderColor

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: rootResumePanel.selected = projectCard.index
                        onClicked: rootResumePanel.choose(projectCard.index)
                    }

                    Column {
                        id: projectColumn

                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: rootResumePanel.rt.rowPadding
                        }
                        spacing: rootResumePanel.rt.lineSpacing

                        Item {
                            width: parent.width
                            height: projectName.implicitHeight

                            Text {
                                id: projectName

                                width: parent.width - projectMeta.width - rootResumePanel.rt.gap
                                text: projectCard.modelData.name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: rootResumePanel.rt.accentColor
                                font.pixelSize: rootResumePanel.rt.namePixelSize
                                font.weight: Font.DemiBold
                            }

                            Text {
                                id: projectMeta

                                anchors.right: parent.right
                                anchors.baseline: projectName.baseline
                                text: projectCard.modelData.branch + " · " + wording.ago(rootResumePanel.controller.now - projectCard.modelData.at)
                                textFormat: Text.PlainText
                                color: rootResumePanel.rt.dimColor
                                font.pixelSize: rootResumePanel.rt.metaPixelSize
                            }
                        }

                        Repeater {
                            // The first project gets the whole story, the others the two lines that matter most.
                            model: wording.lines(projectCard.modelData, rootResumePanel.controller.now).slice(0, projectCard.index === 0 ? 6 : 2)

                            Row {
                                id: line

                                required property var modelData
                                readonly property color tone: ({
                                        "dim": rootResumePanel.rt.dimColor,
                                        "waiting": rootResumePanel.rt.waitingColor,
                                        "error": rootResumePanel.rt.errorColor
                                    })[modelData.tone] ?? rootResumePanel.rt.textColor

                                spacing: 8

                                Text {
                                    width: 18
                                    text: line.modelData.icon
                                    color: line.tone
                                    font.family: rootResumePanel.theme.iconFontFamily
                                    font.pixelSize: rootResumePanel.rt.bodyPixelSize
                                }

                                Text {
                                    width: projectColumn.width - 26
                                    text: line.modelData.text
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: line.tone
                                    font.pixelSize: rootResumePanel.rt.bodyPixelSize
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    function move(step) {
        const count = controller.projects.length;

        if (count > 0)
            selected = (selected + step + count) % count;
    }

    function choose(index) {
        const project = controller.projects[index];

        if (project)
            controller.openProject(project.id);
    }
}
