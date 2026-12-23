import QtQuick
import Quickshell.Io
import "../../components" as Components

// Everything Displays shows, without a frame: the profiles, the canvas, the chosen
// monitor and the footer. DisplaysWindow and DisplaysPanel (the full-screen page) host
// it; Ctrl+Enter asks the controller to swap them. The draft lives in DisplaysService.
Item {
    id: rootDisplaysBody

    required property QtObject theme
    required property QtObject service
    property bool windowed: true
    // The screen a full-screen page sits on. Its name card would only cover the page.
    property string coveredScreen: ""
    // The page drives this; the window leaves it at rest (Hyprland animates windows).
    property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: 1
        slots: 4
    }

    readonly property QtObject t: theme.modules.displays
    readonly property QtObject tokens: theme.modules.qyuiLook
    readonly property string wallpaperSource: wallpaperFile.text().trim().length > 0 ? "file://" + wallpaperFile.text().trim() : ""

    property string selectedName: ""
    readonly property var selected: service.draft.find(monitor => monitor.name === selectedName) || service.draft.find(monitor => monitor.focused) || service.draft[0] || null
    readonly property bool lastOneOn: selected !== null && selected.enabled && service.draftEnabled.length === 1

    // The mode list as two short choices: a resolution, then its refresh rates.
    readonly property var modes: selected ? selected.modes : []
    readonly property string resolution: selected ? selected.mode.split("@")[0] : ""
    readonly property string rate: selected ? selected.mode.split("@")[1] || "" : ""
    readonly property var resolutions: [...new Set(modes.map(mode => mode.split("@")[0]))]
    readonly property var rates: [...new Set(modes.filter(mode => mode.split("@")[0] === resolution).map(mode => mode.split("@")[1] || ""))]

    signal closeRequested
    signal modeToggleRequested

    function selectBy(step) {
        const list = service.draft;

        if (list.length > 0)
            selectedName = list[(list.indexOf(selected) + step + list.length) % list.length].name;
    }

    // A new resolution keeps the refresh rate, or the nearest one it has.
    function pickResolution(value) {
        const wanted = Number(rate);
        const fitting = modes.filter(mode => mode.split("@")[0] === value);
        const off = mode => Math.abs(Number(mode.split("@")[1]) - wanted);

        service.setMode(selected.name, fitting.reduce((best, mode) => off(mode) < off(best) ? mode : best));
    }

    function statusLine() {
        if (service.errorText.length > 0)
            return service.errorText;
        if (service.confirming)
            return "Waiting for your answer";
        if (service.dirty)
            return "Changed, not applied yet";

        const on = service.enabledNames.length;
        const off = service.offNames.length;

        return on + (on === 1 ? " screen on" : " screens on") + (off > 0 ? ", " + off + " off" : "");
    }

    FileView {
        id: wallpaperFile

        path: rootDisplaysBody.theme.modules.wallpaper.currentWallpaperFile
        blockLoading: true
        printErrors: false
    }

    Shortcut {
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        context: Qt.WindowShortcut
        onActivated: rootDisplaysBody.modeToggleRequested()
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: rootDisplaysBody.closeRequested()
    }

    Shortcut {
        sequence: "Ctrl+R"
        context: Qt.WindowShortcut
        onActivated: rootDisplaysBody.service.refresh()
    }

    Shortcut {
        sequence: "Tab"
        context: Qt.WindowShortcut
        onActivated: rootDisplaysBody.selectBy(1)
    }

    Shortcut {
        sequence: "Backtab"
        context: Qt.WindowShortcut
        onActivated: rootDisplaysBody.selectBy(-1)
    }

    component Heading: Text {
        color: rootDisplaysBody.t.secondaryTextColor
        font.pixelSize: rootDisplaysBody.t.headingPixelSize
        font.weight: Font.DemiBold
        font.letterSpacing: 1.5
    }

    component Card: Rectangle {
        radius: rootDisplaysBody.t.frameRadius
        color: rootDisplaysBody.t.frameColor
        border.width: 1
        border.color: rootDisplaysBody.t.borderColor
    }

    // --- the profiles: big words, click one to switch ------------------------------------
    Column {
        id: header

        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        opacity: rootDisplaysBody.entrance.shown(0)
        transform: Translate {
            y: -rootDisplaysBody.entrance.rise(0) / 2
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootDisplaysBody.t.profileGap
            // Many profiles shrink a little rather than run off the edge.
            scale: Math.min(1, rootDisplaysBody.width / Math.max(1, implicitWidth))

            Repeater {
                model: rootDisplaysBody.service.profileChoices

                Column {
                    id: profile

                    required property var modelData
                    readonly property bool builtIn: modelData.id === rootDisplaysBody.service.builtInId

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: !profile.builtIn ? profile.modelData.name : profile.modelData.active && rootDisplaysBody.service.profile.length > 0 ? rootDisplaysBody.service.profile : "auto"
                        textFormat: Text.PlainText
                        color: profile.modelData.active ? rootDisplaysBody.t.accentColor : profileMouse.containsMouse ? rootDisplaysBody.t.primaryTextColor : rootDisplaysBody.t.secondaryTextColor
                        font.pixelSize: rootDisplaysBody.t.profilePixelSize
                        font.weight: Font.Light

                        // The whole word and, by the margin, the line under it.
                        MouseArea {
                            id: profileMouse

                            anchors.fill: parent
                            anchors.margins: -10
                            anchors.bottomMargin: -26
                            enabled: !rootDisplaysBody.service.confirming
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!profile.modelData.active)
                                    rootDisplaysBody.service.activate(profile.modelData.name);
                            }
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: profile.builtIn ? "built-in" : "saved"
                        color: rootDisplaysBody.t.secondaryTextColor
                        font.pixelSize: rootDisplaysBody.t.smallPixelSize
                        bottomPadding: 5
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: profile.modelData.active ? 22 : 0
                        height: 3
                        radius: 1.5
                        color: rootDisplaysBody.t.accentColor
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: rootDisplaysBody.statusLine()
            color: rootDisplaysBody.service.errorText.length > 0 ? rootDisplaysBody.t.errorColor : rootDisplaysBody.service.dirty ? rootDisplaysBody.t.accentColor : rootDisplaysBody.t.faintTextColor
            font.pixelSize: rootDisplaysBody.t.smallPixelSize
        }
    }

    // --- the canvas: the monitors, to scale ----------------------------------------------
    Card {
        id: canvasCard

        anchors {
            left: parent.left
            right: details.left
            top: header.bottom
            bottom: footer.top
            topMargin: rootDisplaysBody.t.sectionSpacing
            rightMargin: rootDisplaysBody.t.sectionSpacing
            bottomMargin: rootDisplaysBody.t.sectionSpacing
        }
        opacity: rootDisplaysBody.entrance.shown(1)
        scale: rootDisplaysBody.entrance.scale(1)
        transform: Translate {
            y: rootDisplaysBody.entrance.rise(1)
        }

        Item {
            id: canvas

            // Held still during a drag. Otherwise the layout's new bounds
            // rescale the canvas while you are aiming at it.
            property var dragBounds: null
            readonly property var bounds: dragBounds || rootDisplaysBody.service.draftBounds
            readonly property real availableWidth: width - rootDisplaysBody.t.canvasPadding * 2
            readonly property real availableHeight: height - rootDisplaysBody.t.canvasPadding * 2
            readonly property real ratio: bounds.width > 0 && bounds.height > 0 ? Math.max(0.01, Math.min(availableWidth / bounds.width, availableHeight / bounds.height, rootDisplaysBody.t.canvasMaxRatio)) : 0
            readonly property real originX: (width - bounds.width * ratio) / 2
            readonly property real originY: (height - bounds.height * ratio) / 2

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                bottom: offColumn.visible ? offColumn.top : parent.bottom
            }

            Repeater {
                model: rootDisplaysBody.service.enabledNames

                DisplaysMonitorCard {
                    required property string modelData
                    property real startX: 0
                    property real startY: 0

                    theme: rootDisplaysBody.theme
                    wallpaperSource: rootDisplaysBody.wallpaperSource
                    monitor: rootDisplaysBody.service.draft.find(item => item.name === modelData) || { name: modelData, label: "", enabled: true, x: 0, y: 0, logicalWidth: 0, logicalHeight: 0, pixelWidth: 0, pixelHeight: 0 }
                    selected: rootDisplaysBody.selected !== null && rootDisplaysBody.selected.name === modelData
                    draggable: rootDisplaysBody.service.draftEnabled.length > 1
                    x: canvas.originX + (monitor.x - canvas.bounds.minX) * canvas.ratio
                    y: canvas.originY + (monitor.y - canvas.bounds.minY) * canvas.ratio
                    width: monitor.logicalWidth * canvas.ratio
                    height: monitor.logicalHeight * canvas.ratio

                    onClicked: {
                        rootDisplaysBody.selectedName = modelData;
                        if (modelData !== rootDisplaysBody.coveredScreen)
                            rootDisplaysBody.service.identify(modelData);
                    }
                    onDragStarted: {
                        rootDisplaysBody.selectedName = modelData;
                        canvas.dragBounds = rootDisplaysBody.service.draftBounds;
                        startX = monitor.x;
                        startY = monitor.y;
                    }
                    onDragMoved: (deltaX, deltaY) => rootDisplaysBody.service.dragTo(modelData, startX + deltaX / canvas.ratio, startY + deltaY / canvas.ratio)
                    onDragFinished: canvas.dragBounds = null
                }
            }
        }

        // Connected, but switched off.
        Column {
            id: offColumn

            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: rootDisplaysBody.t.detailsPadding
            }
            visible: rootDisplaysBody.service.offNames.length > 0
            spacing: rootDisplaysBody.t.headingSpacing

            Heading {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "OFF"
            }

            Row {
                spacing: rootDisplaysBody.t.offRowSpacing

                Repeater {
                    model: rootDisplaysBody.service.offNames

                    DisplaysMonitorCard {
                        required property string modelData

                        theme: rootDisplaysBody.theme
                        monitor: rootDisplaysBody.service.draft.find(item => item.name === modelData) || { name: modelData, label: "", enabled: false, logicalWidth: 16, logicalHeight: 10, pixelWidth: 0, pixelHeight: 0 }
                        selected: rootDisplaysBody.selected !== null && rootDisplaysBody.selected.name === modelData
                        height: rootDisplaysBody.t.offCardHeight
                        width: height * (monitor.logicalHeight > 0 ? monitor.logicalWidth / monitor.logicalHeight : 1.6)
                        onClicked: rootDisplaysBody.selectedName = modelData
                    }
                }
            }
        }
    }

    // --- the chosen monitor --------------------------------------------------------------
    Card {
        id: details

        readonly property bool on: rootDisplaysBody.selected !== null && rootDisplaysBody.selected.enabled

        anchors {
            right: parent.right
            top: canvasCard.top
            bottom: canvasCard.bottom
        }
        width: rootDisplaysBody.t.detailsWidth
        opacity: rootDisplaysBody.entrance.shown(2)
        scale: rootDisplaysBody.entrance.scale(2)
        transform: Translate {
            y: rootDisplaysBody.entrance.rise(2)
        }

        Item {
            anchors.fill: parent
            anchors.margins: rootDisplaysBody.t.detailsPadding

            Column {
                id: identity

                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                }
                spacing: 4

                Item {
                    width: parent.width
                    height: nameText.implicitHeight

                    Text {
                        id: nameText

                        anchors.left: parent.left
                        anchors.right: enabledSwitch.left
                        anchors.rightMargin: 12
                        text: rootDisplaysBody.selected ? rootDisplaysBody.selected.label : "No monitors reported"
                        textFormat: Text.PlainText
                        color: rootDisplaysBody.t.primaryTextColor
                        font.pixelSize: rootDisplaysBody.t.namePixelSize
                        font.weight: Font.Light
                        elide: Text.ElideRight
                    }

                    Components.QySwitch {
                        id: enabledSwitch

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: rootDisplaysBody.selected !== null
                        enabled: !rootDisplaysBody.lastOneOn
                        opacity: enabled ? 1 : 0.45
                        tokens: rootDisplaysBody.tokens
                        checked: details.on
                        onToggled: rootDisplaysBody.service.setEnabled(rootDisplaysBody.selected.name, !rootDisplaysBody.selected.enabled)
                    }
                }

                Text {
                    width: parent.width
                    text: rootDisplaysBody.selected ? rootDisplaysBody.selected.name + "  ·  " + rootDisplaysBody.selected.description : ""
                    textFormat: Text.PlainText
                    color: rootDisplaysBody.t.faintTextColor
                    font.pixelSize: rootDisplaysBody.t.smallPixelSize
                    elide: Text.ElideRight
                }

                Text {
                    visible: rootDisplaysBody.selected !== null && !details.on
                    topPadding: rootDisplaysBody.t.groupSpacing
                    text: "Connected, but switched off."
                    color: rootDisplaysBody.t.secondaryTextColor
                    font.pixelSize: rootDisplaysBody.t.bodyPixelSize
                }
            }

            Heading {
                id: resolutionHeading

                anchors.top: identity.bottom
                anchors.topMargin: rootDisplaysBody.t.groupSpacing
                visible: details.on
                text: "RESOLUTION"
            }

            ListView {
                id: resolutionList

                readonly property int currentRow: rootDisplaysBody.resolutions.indexOf(rootDisplaysBody.resolution)

                function reveal() {
                    if (currentRow >= 0)
                        positionViewAtIndex(currentRow, ListView.Contain);
                }

                anchors {
                    left: parent.left
                    right: parent.right
                    top: resolutionHeading.bottom
                    bottom: choices.top
                    topMargin: rootDisplaysBody.t.headingSpacing
                    bottomMargin: rootDisplaysBody.t.groupSpacing
                }
                visible: details.on
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: rootDisplaysBody.resolutions
                onModelChanged: Qt.callLater(reveal)
                onHeightChanged: Qt.callLater(reveal)

                Components.QyGlide {
                    parent: resolutionList.contentItem
                    z: -1
                    visible: resolutionList.currentRow >= 0
                    tokens: rootDisplaysBody.tokens
                    width: resolutionList.width
                    rowHeight: rootDisplaysBody.t.modeRowHeight
                    targetY: Math.max(0, resolutionList.currentRow) * rootDisplaysBody.t.modeRowHeight
                }

                delegate: Item {
                    id: resolutionRow

                    required property string modelData
                    readonly property bool current: modelData === rootDisplaysBody.resolution

                    width: ListView.view.width
                    height: rootDisplaysBody.t.modeRowHeight

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 14
                        text: resolutionRow.modelData.replace("x", " × ")
                        color: resolutionRow.current ? rootDisplaysBody.t.accentColor : resolutionMouse.containsMouse ? rootDisplaysBody.t.primaryTextColor : rootDisplaysBody.t.secondaryTextColor
                        font.pixelSize: rootDisplaysBody.t.bodyPixelSize
                        font.weight: resolutionRow.current ? Font.DemiBold : Font.Normal
                    }

                    MouseArea {
                        id: resolutionMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!resolutionRow.current)
                                rootDisplaysBody.pickResolution(resolutionRow.modelData);
                        }
                    }
                }
            }

            Column {
                id: choices

                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: actions.top
                    bottomMargin: rootDisplaysBody.t.groupSpacing
                }
                visible: details.on
                spacing: rootDisplaysBody.t.headingSpacing

                Heading {
                    text: "REFRESH RATE, HZ"
                }

                Flow {
                    width: parent.width
                    spacing: 6
                    bottomPadding: rootDisplaysBody.t.groupSpacing - parent.spacing

                    Repeater {
                        model: rootDisplaysBody.rates

                        Components.QyButton {
                            required property string modelData

                            tokens: rootDisplaysBody.tokens
                            text: String(Number(modelData))
                            checked: modelData === rootDisplaysBody.rate
                            onClicked: rootDisplaysBody.service.setMode(rootDisplaysBody.selected.name, rootDisplaysBody.resolution + "@" + modelData)
                        }
                    }
                }

                Heading {
                    text: "SCALE"
                }

                Components.QySegmented {
                    tokens: rootDisplaysBody.tokens
                    options: rootDisplaysBody.t.scaleOptions
                    current: rootDisplaysBody.selected ? String(rootDisplaysBody.selected.scale) : ""
                    onPicked: option => rootDisplaysBody.service.setScale(rootDisplaysBody.selected.name, option)
                }

                Heading {
                    topPadding: rootDisplaysBody.t.groupSpacing - parent.spacing
                    text: "ROTATION"
                }

                Components.QySegmented {
                    tokens: rootDisplaysBody.tokens
                    options: rootDisplaysBody.t.rotationOptions
                    current: rootDisplaysBody.selected ? (rootDisplaysBody.t.rotationOptions[rootDisplaysBody.selected.transform] || "") : ""
                    onPicked: option => rootDisplaysBody.service.setTransform(rootDisplaysBody.selected.name, rootDisplaysBody.t.rotationOptions.indexOf(option))
                }
            }

            // Here only when there is something to apply. The place is kept either way.
            Row {
                id: actions

                anchors.right: parent.right
                anchors.bottom: parent.bottom
                spacing: 8
                enabled: rootDisplaysBody.service.dirty && !rootDisplaysBody.service.confirming
                opacity: enabled ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                    }
                }

                Components.QyButton {
                    tokens: rootDisplaysBody.tokens
                    text: "Cancel"
                    onClicked: rootDisplaysBody.service.discard()
                }

                Components.QyButton {
                    tokens: rootDisplaysBody.tokens
                    text: "Apply"
                    checked: true
                    onClicked: rootDisplaysBody.service.applyDraft()
                }
            }
        }
    }

    // --- the footer: keeping profiles, and the other frame -------------------------------
    Column {
        id: footer

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        spacing: 12
        opacity: rootDisplaysBody.entrance.shown(3)

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Components.QyTextField {
                id: profileName

                width: rootDisplaysBody.t.profileFieldWidth
                tokens: rootDisplaysBody.tokens
                placeholder: "Profile name"
            }

            Components.QyButton {
                tokens: rootDisplaysBody.tokens
                text: "Save as new"
                enabled: !rootDisplaysBody.service.confirming && rootDisplaysBody.service.validNewName(profileName.currentText)
                onClicked: rootDisplaysBody.service.saveAs(profileName.currentText)
            }

            Components.QyButton {
                visible: rootDisplaysBody.service.activeLayout !== null
                tokens: rootDisplaysBody.tokens
                text: "Rename"
                enabled: !rootDisplaysBody.service.confirming && rootDisplaysBody.service.validNewName(profileName.currentText)
                onClicked: rootDisplaysBody.service.rename(rootDisplaysBody.service.activeLayout.name, profileName.currentText)
            }

            Components.QyButton {
                visible: rootDisplaysBody.service.activeLayout !== null
                tokens: rootDisplaysBody.tokens
                text: "Delete"
                enabled: !rootDisplaysBody.service.confirming
                onClicked: rootDisplaysBody.service.remove(rootDisplaysBody.service.activeLayout.name)
            }

            Components.QyButton {
                tokens: rootDisplaysBody.tokens
                text: "Refresh"
                onClicked: rootDisplaysBody.service.refresh()
            }

            Components.QyButton {
                tokens: rootDisplaysBody.tokens
                text: rootDisplaysBody.windowed ? "⤢  Full screen" : "⤡  Window"
                onClicked: rootDisplaysBody.modeToggleRequested()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "drag to place   Tab next screen   Ctrl+R refresh   Ctrl+Enter " + (rootDisplaysBody.windowed ? "full screen" : "window") + "   Esc close"
            color: rootDisplaysBody.t.faintTextColor
            font.pixelSize: rootDisplaysBody.t.smallPixelSize
        }
    }
}
