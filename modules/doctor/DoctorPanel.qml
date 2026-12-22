import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../resume" as ResumeModule
import "../../components" as Components

// The doctor's page, in the QuestLog journal's family: a heartbeat, one number, and a
// card per problem. The chosen one is wide: what is wrong, the command to start with,
// and the put-off buttons. ←→ or Tab choose, C or Enter copy, D tomorrow, W next week.
PanelWindow {
    id: rootDoctorPanel

    required property QtObject controller
    required property QtObject theme
    required property var targetScreen

    readonly property QtObject dt: theme.modules.doctor
    readonly property var problems: controller.problems
    readonly property int urgentCount: problems.filter(problem => problem.level === "urgent").length
    property int selected: 0
    // The wide card's content decides the row's height; the narrow ones follow.
    property real wideContentHeight: 0
    readonly property real cardHeight: Math.max(dt.cardMinHeight, wideContentHeight + dt.padding * 2)
    property real presence: 0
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

    // Not qreep-blurred-: the page blurs the wallpaper itself, like the QuestLog journal,
    // and the scrim is too opaque for that rule's contract.
    WlrLayershell.namespace: "qreep-doctor"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: controller.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: controller.open ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: Qt.callLater(() => presence = controller.open ? 1 : 0)

    // Linear on purpose: the entrance shapes each piece with its own curve.
    Behavior on presence {
        NumberAnimation {
            duration: rootDoctorPanel.controller.open ? rootDoctorPanel.dt.enterDuration : rootDoctorPanel.dt.exitDuration
        }
    }

    // Slots, earliest first: the heartbeat, up to two numbers, the cards, the footer.
    readonly property int firstCard: 3
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootDoctorPanel.presence
        leaving: !rootDoctorPanel.controller.open
        slots: rootDoctorPanel.firstCard + rootDoctorPanel.problems.length + 1
    }

    ResumeModule.ResumeText {
        id: wording
    }

    Timer {
        id: copiedTimer

        interval: rootDoctorPanel.dt.copiedDuration
        onTriggered: rootDoctorPanel.copiedId = ""
    }

    Connections {
        target: rootDoctorPanel.controller

        function onOpenChanged() {
            rootDoctorPanel.presence = rootDoctorPanel.controller.open ? 1 : 0;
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
        sequences: ["Right", "Down", "Tab"]
        onActivated: rootDoctorPanel.move(1)
    }

    Shortcut {
        sequences: ["Left", "Up", "Shift+Tab"]
        onActivated: rootDoctorPanel.move(-1)
    }

    Shortcut {
        sequences: ["C", "Return", "Enter"]
        onActivated: rootDoctorPanel.copy(rootDoctorPanel.problems[rootDoctorPanel.selected])
    }

    Shortcut {
        sequence: "D"
        onActivated: rootDoctorPanel.putOff("1d")
    }

    Shortcut {
        sequence: "W"
        onActivated: rootDoctorPanel.putOff("1w")
    }

    // --- backdrop: the wallpaper, blurred, under a scrim ------------------------------
    FileView {
        id: wallpaperFile

        path: rootDoctorPanel.theme.modules.wallpaper.currentWallpaperFile
        blockLoading: true
        printErrors: false
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: wallpaperFile.text().trim().length > 0 ? "file://" + wallpaperFile.text().trim() : ""
        cache: false
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        opacity: rootDoctorPanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootDoctorPanel.dt.scrimColor
        opacity: rootDoctorPanel.entrance.backdrop()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootDoctorPanel.controller.hide()
    }

    // --- the page ---------------------------------------------------------------------
    Column {
        id: page

        anchors.centerIn: parent
        spacing: 40
        scale: Math.min(1, (rootDoctorPanel.width - rootDoctorPanel.dt.pageMargin * 2) / implicitWidth, (rootDoctorPanel.height - rootDoctorPanel.dt.pageMargin * 2) / implicitHeight)

        DoctorPulse {
            anchors.horizontalCenter: parent.horizontalCenter
            dt: rootDoctorPanel.dt
            warnings: rootDoctorPanel.problems.length - rootDoctorPanel.urgentCount
            urgent: rootDoctorPanel.urgentCount
            running: rootDoctorPanel.visible && rootDoctorPanel.presence > 0
            reveal: rootDoctorPanel.entrance.reveal(0)
            opacity: rootDoctorPanel.entrance.shown(0)
        }

        // One number, and what you put off.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 110

            Repeater {
                model: rootDoctorPanel.numbers()

                Column {
                    required property var modelData
                    required property int index

                    opacity: rootDoctorPanel.entrance.shown(1 + index)
                    transform: Translate {
                        y: -rootDoctorPanel.entrance.rise(1 + index) / 2
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: rootDoctorPanel.entrance.count(parent.modelData.value, 1 + parent.index)
                        color: parent.modelData.tone
                        font.pixelSize: rootDoctorPanel.dt.numberPixelSize
                        font.weight: Font.Light
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.label
                        color: rootDoctorPanel.dt.dimColor
                        font.pixelSize: rootDoctorPanel.dt.captionPixelSize
                    }
                }
            }
        }

        // A card per problem.
        Row {
            visible: rootDoctorPanel.problems.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootDoctorPanel.dt.gap

            Repeater {
                model: rootDoctorPanel.problems

                Rectangle {
                    id: card

                    required property var modelData
                    required property int index

                    readonly property bool wide: index === rootDoctorPanel.selected
                    readonly property real needs: wideTop.implicitHeight + wideBottom.implicitHeight + 36

                    onNeedsChanged: if (wide) rootDoctorPanel.wideContentHeight = needs
                    onWideChanged: if (wide) rootDoctorPanel.wideContentHeight = needs
                    Component.onCompleted: if (wide) rootDoctorPanel.wideContentHeight = needs
                    readonly property color tone: rootDoctorPanel.dt.levelColor(modelData.level)

                    width: wide ? rootDoctorPanel.dt.wideCard : rootDoctorPanel.dt.narrowCard
                    height: rootDoctorPanel.cardHeight
                    opacity: rootDoctorPanel.entrance.shown(rootDoctorPanel.firstCard + index)
                    scale: rootDoctorPanel.entrance.scale(rootDoctorPanel.firstCard + index)
                    transform: Translate {
                        y: rootDoctorPanel.entrance.rise(rootDoctorPanel.firstCard + card.index)
                    }
                    radius: rootDoctorPanel.dt.radius
                    color: wide ? rootDoctorPanel.dt.wideCardColor : rootDoctorPanel.dt.cardColor
                    border.width: 1
                    border.color: wide ? Qt.alpha(tone, 0.5) : rootDoctorPanel.dt.borderColor
                    clip: true

                    Behavior on width {
                        NumberAnimation {
                            duration: rootDoctorPanel.dt.animationDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: card.wide ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: rootDoctorPanel.selected = card.index
                    }

                    // Narrow: a ring in the problem's colour, and its name.
                    Column {
                        anchors.centerIn: parent
                        width: rootDoctorPanel.dt.narrowCard - rootDoctorPanel.dt.padding
                        spacing: 24
                        opacity: card.wide ? 0 : 1
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: rootDoctorPanel.dt.animationDuration / 2
                            }
                        }

                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: rootDoctorPanel.dt.ringSize
                            height: width

                            Shape {
                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    strokeColor: card.tone
                                    strokeWidth: card.modelData.level === "urgent" ? 10 : 6
                                    fillColor: "transparent"

                                    PathAngleArc {
                                        centerX: rootDoctorPanel.dt.ringSize / 2
                                        centerY: rootDoctorPanel.dt.ringSize / 2
                                        radiusX: rootDoctorPanel.dt.ringSize / 2 - 8
                                        radiusY: radiusX
                                        sweepAngle: 360
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: card.modelData.level
                                color: card.tone
                                font.pixelSize: rootDoctorPanel.dt.captionPixelSize
                                font.weight: Font.Light
                            }
                        }

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: card.modelData.title
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            color: rootDoctorPanel.dt.textColor
                            font.pixelSize: rootDoctorPanel.dt.namePixelSize
                            font.weight: Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "noticed " + wording.ago(rootDoctorPanel.controller.checkedAt - card.modelData.since)
                            color: rootDoctorPanel.dt.dimColor
                            font.pixelSize: rootDoctorPanel.dt.metaPixelSize
                        }
                    }

                    // Wide: everything about it.
                    Item {
                        anchors.fill: parent
                        anchors.margins: rootDoctorPanel.dt.padding
                        opacity: card.wide ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: rootDoctorPanel.dt.animationDuration
                            }
                        }

                        Column {
                            id: wideTop

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: 16

                            Item {
                                width: parent.width
                                height: levelLabel.implicitHeight

                                Text {
                                    id: levelLabel

                                    text: card.modelData.level === "urgent" ? "URGENT" : "WARNING"
                                    color: card.tone
                                    font.pixelSize: rootDoctorPanel.dt.headingPixelSize
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 1.5
                                }

                                Text {
                                    anchors.right: parent.right
                                    text: "noticed " + wording.ago(rootDoctorPanel.controller.checkedAt - card.modelData.since) + (rootDoctorPanel.problems.length > 1 ? "   ·   " + (card.index + 1) + " of " + rootDoctorPanel.problems.length : "")
                                    color: rootDoctorPanel.dt.dimColor
                                    font.pixelSize: rootDoctorPanel.dt.metaPixelSize
                                }
                            }

                            Text {
                                width: parent.width
                                text: card.modelData.title
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                color: rootDoctorPanel.dt.textColor
                                font.pixelSize: rootDoctorPanel.dt.titlePixelSize
                                font.weight: Font.DemiBold
                            }

                            Text {
                                width: parent.width
                                text: card.modelData.detail
                                textFormat: Text.PlainText
                                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                maximumLineCount: 5
                                elide: Text.ElideRight
                                lineHeight: 1.15
                                color: rootDoctorPanel.dt.dimColor
                                font.pixelSize: rootDoctorPanel.dt.bodyPixelSize
                            }
                        }

                        Column {
                            id: wideBottom

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            spacing: 18

                            Rectangle {
                                visible: card.modelData.command.length > 0
                                width: parent.width
                                height: command.implicitHeight + 22
                                radius: 12
                                color: commandMouse.containsMouse ? Qt.alpha(rootDoctorPanel.dt.accentColor, 0.12) : rootDoctorPanel.dt.commandColor

                                Text {
                                    id: command

                                    anchors {
                                        left: parent.left
                                        right: copyLabel.left
                                        verticalCenter: parent.verticalCenter
                                        leftMargin: 16
                                        rightMargin: 12
                                    }
                                    text: card.modelData.command
                                    textFormat: Text.PlainText
                                    wrapMode: Text.WrapAnywhere
                                    color: rootDoctorPanel.dt.textColor
                                    font.family: "monospace"
                                    font.pixelSize: rootDoctorPanel.dt.metaPixelSize + 1
                                }

                                Text {
                                    id: copyLabel

                                    anchors.right: parent.right
                                    anchors.rightMargin: 16
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: rootDoctorPanel.copiedId === card.modelData.id ? "copied" : "copy"
                                    color: commandMouse.containsMouse || rootDoctorPanel.copiedId === card.modelData.id ? rootDoctorPanel.dt.accentColor : rootDoctorPanel.dt.dimColor
                                    font.pixelSize: rootDoctorPanel.dt.metaPixelSize
                                }

                                MouseArea {
                                    id: commandMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: rootDoctorPanel.copy(card.modelData)
                                }
                            }

                            Row {
                                spacing: 10

                                DoctorAction {
                                    dt: rootDoctorPanel.dt
                                    text: "Quiet until tomorrow"
                                    onClicked: rootDoctorPanel.controller.later(card.modelData.id, "1d")
                                }

                                DoctorAction {
                                    dt: rootDoctorPanel.dt
                                    text: "Quiet for a week"
                                    onClicked: rootDoctorPanel.controller.later(card.modelData.id, "1w")
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, rootDoctorPanel.dt.pulseWidth)
            opacity: rootDoctorPanel.entrance.shown(rootDoctorPanel.firstCard + rootDoctorPanel.problems.length)
            text: rootDoctorPanel.footer()
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: rootDoctorPanel.controller.failure.length > 0 ? rootDoctorPanel.dt.urgentColor : rootDoctorPanel.dt.dimColor
            font.pixelSize: rootDoctorPanel.dt.captionPixelSize
        }
    }

    function numbers() {
        const count = problems.length;
        const found = [];

        if (count === 0)
            found.push({ value: "all well", label: controller.checking ? "checking…" : controller.checkedAt > 0 ? "checked " + wording.ago(Date.now() / 1000 - controller.checkedAt) : "not checked yet", tone: dt.goodColor });
        else
            found.push({ value: count, label: count === 1 ? "thing is wrong" : "things are wrong", tone: urgentCount > 0 ? dt.urgentColor : dt.warningColor });
        if (controller.putOff > 0)
            found.push({ value: controller.putOff, label: "put off for later", tone: dt.dimColor });
        return found;
    }

    function footer() {
        const lines = [];

        if (controller.failure.length > 0)
            lines.push("The check itself failed: " + controller.failure);
        for (const skip of controller.skipped)
            lines.push(skip.check.charAt(0).toUpperCase() + skip.check.slice(1) + ": " + skip.reason);
        if (controller.skipped.length > 0 && problems.length === 0)
            lines.push("Not everything could be checked, so \"all well\" covers only the rest.");
        lines.push(problems.length > 0 ? "←→ choose   C copy   D tomorrow   W next week   Esc" : "Esc");
        return lines.join("\n");
    }

    function move(step) {
        const count = problems.length;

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
        const problem = problems[selected];

        if (problem)
            controller.later(problem.id, time);
    }
}
