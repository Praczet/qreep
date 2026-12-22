import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components" as Components

// "Where was I?", in the journal's style: a heading, the projects you touched last as
// cards side by side (newest on the left) on a thread that runs back in time, and a
// line of keys. As a greeting it takes no keyboard and lets every click outside the
// cards through; opened on purpose it dims the screen and takes the keys.
PanelWindow {
    id: rootResumePanel

    required property QtObject controller
    required property QtObject theme
    required property var targetScreen

    readonly property QtObject rt: theme.modules.resume
    readonly property bool greeting: controller.greeting
    readonly property var projects: controller.projects
    property int selected: 0
    property real presence: 0

    screen: targetScreen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // A greeting must not eat your clicks or keys; only the page's own pieces take the mouse.
    // While it leaves, nothing does.
    mask: !controller.open ? passThrough : greeting ? pageRegion : null

    WlrLayershell.namespace: "qreep-blurred-resume"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: greeting || !controller.open ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

    Region {
        id: pageRegion

        item: page
    }

    Region {
        id: passThrough
    }

    // Slots: the heading, a card per project, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootResumePanel.presence
        leaving: !rootResumePanel.controller.open
        slots: rootResumePanel.projects.length + 2
    }

    // Linear on purpose: the entrance shapes each piece with its own curve.
    Behavior on presence {
        NumberAnimation {
            duration: rootResumePanel.controller.open ? rootResumePanel.rt.enterDuration : rootResumePanel.rt.exitDuration
        }
    }

    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: Qt.callLater(() => presence = controller.open ? 1 : 0)

    Connections {
        target: rootResumePanel.controller

        function onOpenChanged() {
            rootResumePanel.presence = rootResumePanel.controller.open ? 1 : 0;
        }
    }

    ResumeText {
        id: wording
    }

    Shortcut {
        sequence: "Escape"
        onActivated: rootResumePanel.controller.hide()
    }

    Shortcut {
        sequences: ["Right", "Down", "Tab"]
        onActivated: rootResumePanel.move(1)
    }

    Shortcut {
        sequences: ["Left", "Up", "Shift+Tab"]
        onActivated: rootResumePanel.move(-1)
    }

    Shortcut {
        sequences: ["Return", "Enter"]
        onActivated: rootResumePanel.choose(rootResumePanel.selected)
    }

    // Opened on purpose, the page stands on the blurred wallpaper like the other pages.
    FileView {
        id: wallpaperFile

        path: rootResumePanel.theme.modules.wallpaper.currentWallpaperFile
        blockLoading: true
        printErrors: false
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: !rootResumePanel.greeting && wallpaperFile.text().trim().length > 0 ? "file://" + wallpaperFile.text().trim() : ""
        cache: false
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        visible: !rootResumePanel.greeting
        source: wallpaper
        opacity: rootResumePanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        visible: !rootResumePanel.greeting
        color: rootResumePanel.rt.scrimColor
        opacity: rootResumePanel.entrance.backdrop()
    }

    // A greeting lets your clicks through to the screen, so it must not hide it: only a
    // soft dark cloud behind the page, light enough that Hyprland does not blur it.
    RectangularShadow {
        visible: rootResumePanel.greeting
        anchors.centerIn: page
        width: page.width + 80
        height: page.height + 60
        radius: 60
        blur: 90
        spread: 10
        color: rootResumePanel.rt.cloudColor
        opacity: rootResumePanel.entrance.backdrop()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootResumePanel.controller.hide()
    }

    Column {
        id: page

        anchors.centerIn: parent
        spacing: 34

        // --- the heading ---------------------------------------------------------------
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            opacity: rootResumePanel.entrance.shown(0)
            transform: Translate {
                y: -rootResumePanel.entrance.rise(0) / 2
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: rootResumePanel.greeting ? "Welcome back" : "Where was I?"
                color: rootResumePanel.rt.textColor
                font.pixelSize: rootResumePanel.rt.titlePixelSize
                font.weight: Font.Light
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: text.length > 0
                text: rootResumePanel.subtitle()
                color: rootResumePanel.rt.dimColor
                font.pixelSize: rootResumePanel.rt.leadPixelSize
            }
        }

        // --- what is wrong, before anything else ------------------------------------------
        Repeater {
            model: rootResumePanel.controller.errors

            Text {
                required property var modelData

                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, rootResumePanel.rt.cardWidth * 3)
                text: "󰅚  " + modelData.title + ": " + modelData.message
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: rootResumePanel.rt.errorColor
                font.pixelSize: rootResumePanel.rt.bodyPixelSize
                opacity: rootResumePanel.entrance.shown(0)
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text.length > 0
            text: rootResumePanel.controller.problem.length > 0 ? rootResumePanel.controller.problem : rootResumePanel.projects.length === 0 ? "No git project in ~/.config/qreep/places.json has work of yours in it." : ""
            textFormat: Text.PlainText
            color: rootResumePanel.rt.errorColor
            font.pixelSize: rootResumePanel.rt.bodyPixelSize
        }

        // --- the projects, on their thread -------------------------------------------------
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: rootResumePanel.projects.length > 0
            width: cards.width
            height: cards.height

            ResumeThread {
                x: -rootResumePanel.rt.threadTail
                y: -60
                width: cards.width + rootResumePanel.rt.threadTail * 2
                height: 120
                rt: rootResumePanel.rt
                running: rootResumePanel.controller.open
                opacity: rootResumePanel.entrance.shown(1)
                points: rootResumePanel.projects.map((project, index) => ({
                    x: rootResumePanel.rt.threadTail + index * (rootResumePanel.rt.cardWidth + rootResumePanel.rt.cardGap) + rootResumePanel.rt.cardPadding + 5,
                    y: 60
                }))
            }

            Row {
                id: cards

                spacing: rootResumePanel.rt.cardGap

                Repeater {
                    model: rootResumePanel.projects

                    ResumeCard {
                        id: projectCard

                        required property var modelData
                        required property int index

                        width: rootResumePanel.rt.cardWidth
                        height: rootResumePanel.rt.cardHeight
                        rt: rootResumePanel.rt
                        project: modelData
                        lines: wording.lines(modelData, rootResumePanel.controller.now)
                        when: modelData.branch + "  ·  " + wording.ago(rootResumePanel.controller.now - modelData.at)
                        iconFont: rootResumePanel.theme.iconFontFamily
                        selected: index === rootResumePanel.selected
                        opacity: rootResumePanel.entrance.shown(1 + index)
                        scale: rootResumePanel.entrance.scale(1 + index)
                        transform: Translate {
                            y: rootResumePanel.entrance.rise(1 + projectCard.index) - (projectCard.selected ? 8 : 0)

                            Behavior on y {
                                enabled: rootResumePanel.controller.open && rootResumePanel.presence === 1

                                NumberAnimation {
                                    duration: rootResumePanel.rt.selectDuration
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        onChosen: rootResumePanel.selected = index
                        onOpened: rootResumePanel.choose(index)
                    }
                }
            }
        }

        // --- the keys --------------------------------------------------------------------
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootResumePanel.entrance.shown(rootResumePanel.projects.length + 1)
            text: rootResumePanel.greeting ? "Click a project to open it  ·  leaves by itself  ·  ✕" : "←→ project   Enter open in Places   Esc"
            color: rootResumePanel.rt.dimColor
            font.pixelSize: rootResumePanel.rt.metaPixelSize + 1

            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                enabled: rootResumePanel.greeting
                cursorShape: Qt.PointingHandCursor
                onClicked: rootResumePanel.controller.hide()
            }
        }
    }

    function subtitle() {
        if (greeting && controller.awaySeconds >= 60)
            return "away " + wording.duration(controller.awaySeconds) + ". You were here:";
        if (projects.length > 0)
            return "last here " + wording.ago(controller.now - projects[0].at);
        return "";
    }

    function move(step) {
        const count = projects.length;

        if (count > 0)
            selected = (selected + step + count) % count;
    }

    function choose(index) {
        const project = projects[index];

        if (project)
            controller.openProject(project.id);
    }
}
