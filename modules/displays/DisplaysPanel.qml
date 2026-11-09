import QtQuick
import Quickshell
import "../../components" as Components

FloatingWindow {
    id: rootDisplaysPanel

    required property QtObject theme
    required property QtObject service
    readonly property QtObject t: theme.modules.displays
    readonly property QtObject tokens: theme.modules.qyui
    property string selectedName: ""
    readonly property var selected: service.draft.find(monitor => monitor.name === selectedName) || service.draft.find(monitor => monitor.focused) || service.draft[0] || null
    readonly property bool lastOneOn: selected !== null && selected.enabled && service.draftEnabled.length === 1

    signal closeRequested

    function selectBy(step) {
        const list = service.draft;

        if (list.length > 0)
            selectedName = list[(list.indexOf(selected) + step + list.length) % list.length].name;
    }

    function subtitle() {
        if (service.errorText.length > 0)
            return service.errorText;

        if (service.activeLayout)
            return "Profile: " + service.activeLayout.name;

        return service.profile.length > 0 ? "Profile: " + service.profile + " (built-in)" : "No active profile reported";
    }

    title: "Qreep Displays"
    implicitWidth: t.windowWidth
    implicitHeight: t.windowHeight
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: closeRequested()

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: rootDisplaysPanel.closeRequested()
    }

    Shortcut {
        sequence: "Tab"
        context: Qt.WindowShortcut
        onActivated: rootDisplaysPanel.selectBy(1)
    }

    Shortcut {
        sequence: "Backtab"
        context: Qt.WindowShortcut
        onActivated: rootDisplaysPanel.selectBy(-1)
    }

    Rectangle {
        anchors.fill: parent
        radius: rootDisplaysPanel.t.panelRadius
        color: rootDisplaysPanel.t.panelColor
        border.width: 1
        border.color: rootDisplaysPanel.t.borderColor

        Item {
            id: header

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootDisplaysPanel.t.panelPadding
            }
            height: headerText.implicitHeight

            Column {
                id: headerText

                anchors.left: parent.left
                spacing: 2

                Text {
                    text: "Displays"
                    color: rootDisplaysPanel.t.primaryTextColor
                    font.pixelSize: rootDisplaysPanel.t.headingPixelSize
                    font.weight: Font.DemiBold
                }

                Text {
                    text: rootDisplaysPanel.subtitle()
                    color: rootDisplaysPanel.service.errorText.length > 0 ? rootDisplaysPanel.t.errorColor : rootDisplaysPanel.t.secondaryTextColor
                    font.pixelSize: rootDisplaysPanel.t.smallPixelSize
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Components.QyButton {
                    tokens: rootDisplaysPanel.tokens
                    text: "Refresh"
                    onClicked: rootDisplaysPanel.service.refresh()
                }

                Components.QyButton {
                    tokens: rootDisplaysPanel.tokens
                    text: "Close"
                    onClicked: rootDisplaysPanel.closeRequested()
                }
            }
        }

        Rectangle {
            id: details

            anchors {
                top: header.bottom
                right: parent.right
                bottom: parent.bottom
                topMargin: rootDisplaysPanel.t.sectionSpacing
                rightMargin: rootDisplaysPanel.t.panelPadding
                bottomMargin: rootDisplaysPanel.t.panelPadding
            }
            width: rootDisplaysPanel.t.detailsWidth
            radius: rootDisplaysPanel.t.frameRadius
            color: rootDisplaysPanel.t.frameColor

            Column {
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: rootDisplaysPanel.t.detailsPadding
                }
                spacing: rootDisplaysPanel.t.detailRowSpacing

                Item {
                    width: parent.width
                    height: enabledSwitch.implicitHeight

                    Text {
                        anchors.left: parent.left
                        anchors.right: enabledSwitch.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: rootDisplaysPanel.selected ? rootDisplaysPanel.selected.label : "No monitors reported"
                        color: rootDisplaysPanel.t.primaryTextColor
                        font.pixelSize: rootDisplaysPanel.t.cardTitlePixelSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Components.QySwitch {
                        id: enabledSwitch

                        anchors.right: parent.right
                        visible: rootDisplaysPanel.selected !== null
                        enabled: !rootDisplaysPanel.lastOneOn
                        opacity: enabled ? 1 : 0.45
                        tokens: rootDisplaysPanel.tokens
                        checked: rootDisplaysPanel.selected !== null && rootDisplaysPanel.selected.enabled
                        onToggled: rootDisplaysPanel.service.setEnabled(rootDisplaysPanel.selected.name, !rootDisplaysPanel.selected.enabled)
                    }
                }

                Text {
                    width: parent.width
                    visible: rootDisplaysPanel.selected !== null
                    text: rootDisplaysPanel.selected ? rootDisplaysPanel.selected.name + " · " + rootDisplaysPanel.selected.description : ""
                    color: rootDisplaysPanel.t.secondaryTextColor
                    font.pixelSize: rootDisplaysPanel.t.smallPixelSize
                    wrapMode: Text.Wrap
                }

                Column {
                    width: parent.width
                    spacing: rootDisplaysPanel.t.detailRowSpacing
                    visible: rootDisplaysPanel.selected !== null && rootDisplaysPanel.selected.enabled

                    Text {
                        text: "Mode"
                        color: rootDisplaysPanel.t.secondaryTextColor
                        font.pixelSize: rootDisplaysPanel.t.bodyPixelSize
                    }

                    ListView {
                        id: modeList

                        width: parent.width
                        height: rootDisplaysPanel.t.modeListHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: rootDisplaysPanel.selected ? rootDisplaysPanel.selected.modes : []
                        onModelChanged: Qt.callLater(() => {
                            if (rootDisplaysPanel.selected)
                                modeList.positionViewAtIndex(rootDisplaysPanel.selected.modes.indexOf(rootDisplaysPanel.selected.mode), ListView.Center);
                        })

                        delegate: Rectangle {
                            id: modeRow

                            required property string modelData
                            readonly property bool current: rootDisplaysPanel.selected !== null && rootDisplaysPanel.selected.mode === modelData

                            width: ListView.view.width
                            height: rootDisplaysPanel.t.modeRowHeight
                            radius: 4
                            color: current ? rootDisplaysPanel.t.cardSelectedColor : (modeMouse.containsMouse ? rootDisplaysPanel.t.cardHoverColor : "transparent")

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 8
                                text: modeRow.modelData.replace("@", "  @ ") + " Hz"
                                color: modeRow.current ? rootDisplaysPanel.t.accentColor : rootDisplaysPanel.t.primaryTextColor
                                font.pixelSize: rootDisplaysPanel.t.bodyPixelSize
                            }

                            MouseArea {
                                id: modeMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: rootDisplaysPanel.service.setMode(rootDisplaysPanel.selected.name, modeRow.modelData)
                            }
                        }
                    }

                    Text {
                        text: "Scale"
                        color: rootDisplaysPanel.t.secondaryTextColor
                        font.pixelSize: rootDisplaysPanel.t.bodyPixelSize
                    }

                    Components.QySegmented {
                        tokens: rootDisplaysPanel.tokens
                        options: rootDisplaysPanel.t.scaleOptions
                        current: rootDisplaysPanel.selected ? String(rootDisplaysPanel.selected.scale) : ""
                        onPicked: option => rootDisplaysPanel.service.setScale(rootDisplaysPanel.selected.name, option)
                    }

                    Text {
                        text: "Rotation"
                        color: rootDisplaysPanel.t.secondaryTextColor
                        font.pixelSize: rootDisplaysPanel.t.bodyPixelSize
                    }

                    Components.QySegmented {
                        tokens: rootDisplaysPanel.tokens
                        options: rootDisplaysPanel.t.rotationOptions
                        current: rootDisplaysPanel.selected ? (rootDisplaysPanel.t.rotationOptions[rootDisplaysPanel.selected.transform] || "") : ""
                        onPicked: option => rootDisplaysPanel.service.setTransform(rootDisplaysPanel.selected.name, rootDisplaysPanel.t.rotationOptions.indexOf(option))
                    }
                }
            }

            Row {
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    margins: rootDisplaysPanel.t.detailsPadding
                }
                spacing: 8

                Components.QyButton {
                    tokens: rootDisplaysPanel.tokens
                    text: "Cancel"
                    enabled: rootDisplaysPanel.service.dirty && !rootDisplaysPanel.service.confirming
                    onClicked: rootDisplaysPanel.service.discard()
                }

                Components.QyButton {
                    tokens: rootDisplaysPanel.tokens
                    text: "Apply"
                    checked: enabled
                    enabled: rootDisplaysPanel.service.dirty && !rootDisplaysPanel.service.confirming
                    onClicked: rootDisplaysPanel.service.applyDraft()
                }
            }
        }

        Rectangle {
            id: canvasFrame

            anchors {
                left: parent.left
                right: details.left
                top: header.bottom
                bottom: parent.bottom
                topMargin: rootDisplaysPanel.t.sectionSpacing
                leftMargin: rootDisplaysPanel.t.panelPadding
                rightMargin: rootDisplaysPanel.t.sectionSpacing
                bottomMargin: rootDisplaysPanel.t.panelPadding
            }
            radius: rootDisplaysPanel.t.frameRadius
            color: rootDisplaysPanel.t.frameColor
            clip: true

            Column {
                id: profileBar

                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: rootDisplaysPanel.t.detailsPadding
                }
                spacing: rootDisplaysPanel.t.detailRowSpacing

                Flow {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: rootDisplaysPanel.service.profileChoices

                        Components.QyButton {
                            required property var modelData

                            tokens: rootDisplaysPanel.tokens
                            text: modelData.text
                            checked: modelData.active
                            enabled: !rootDisplaysPanel.service.confirming
                            onClicked: {
                                if (!modelData.active)
                                    rootDisplaysPanel.service.activate(modelData.name);
                            }
                        }
                    }
                }

                Row {
                    spacing: 8

                    Components.QyTextField {
                        id: profileName

                        width: rootDisplaysPanel.t.profileFieldWidth
                        tokens: rootDisplaysPanel.tokens
                        placeholder: "Profile name"
                    }

                    Components.QyButton {
                        tokens: rootDisplaysPanel.tokens
                        text: "Save as new"
                        enabled: !rootDisplaysPanel.service.confirming && rootDisplaysPanel.service.validNewName(profileName.currentText)
                        onClicked: rootDisplaysPanel.service.saveAs(profileName.currentText)
                    }

                    Components.QyButton {
                        tokens: rootDisplaysPanel.tokens
                        text: "Rename"
                        enabled: !rootDisplaysPanel.service.confirming && rootDisplaysPanel.service.activeLayout !== null && rootDisplaysPanel.service.validNewName(profileName.currentText)
                        onClicked: rootDisplaysPanel.service.rename(rootDisplaysPanel.service.activeLayout.name, profileName.currentText)
                    }

                    Components.QyButton {
                        tokens: rootDisplaysPanel.tokens
                        text: "Delete"
                        enabled: !rootDisplaysPanel.service.confirming && rootDisplaysPanel.service.activeLayout !== null
                        onClicked: rootDisplaysPanel.service.remove(rootDisplaysPanel.service.activeLayout.name)
                    }
                }
            }

            Item {
                id: canvas

                // Held still during a drag. Otherwise the layout's new bounds
                // rescale the canvas while you are aiming at it.
                property var dragBounds: null
                readonly property var bounds: dragBounds || rootDisplaysPanel.service.draftBounds
                readonly property real availableWidth: width - rootDisplaysPanel.t.canvasPadding * 2
                readonly property real availableHeight: height - rootDisplaysPanel.t.canvasPadding * 2
                readonly property real ratio: bounds.width > 0 && bounds.height > 0 ? Math.min(availableWidth / bounds.width, availableHeight / bounds.height, rootDisplaysPanel.t.canvasMaxRatio) : 0
                readonly property real originX: (width - bounds.width * ratio) / 2
                readonly property real originY: (height - bounds.height * ratio) / 2

                anchors {
                    left: parent.left
                    right: parent.right
                    top: profileBar.bottom
                    bottom: offRow.visible ? offRow.top : parent.bottom
                }

                Repeater {
                    model: rootDisplaysPanel.service.enabledNames

                    DisplaysMonitorCard {
                        id: enabledCard

                        required property string modelData
                        property real startX: 0
                        property real startY: 0

                        theme: rootDisplaysPanel.theme
                        monitor: rootDisplaysPanel.service.draft.find(item => item.name === modelData) || { name: modelData, label: "", enabled: true, x: 0, y: 0, logicalWidth: 0, logicalHeight: 0, pixelWidth: 0, pixelHeight: 0 }
                        selected: rootDisplaysPanel.selected !== null && rootDisplaysPanel.selected.name === modelData
                        draggable: rootDisplaysPanel.service.draftEnabled.length > 1
                        x: canvas.originX + (monitor.x - canvas.bounds.minX) * canvas.ratio
                        y: canvas.originY + (monitor.y - canvas.bounds.minY) * canvas.ratio
                        width: monitor.logicalWidth * canvas.ratio
                        height: monitor.logicalHeight * canvas.ratio

                        onClicked: {
                            rootDisplaysPanel.selectedName = modelData;
                            rootDisplaysPanel.service.identify(modelData);
                        }
                        onDragStarted: {
                            rootDisplaysPanel.selectedName = modelData;
                            canvas.dragBounds = rootDisplaysPanel.service.draftBounds;
                            startX = monitor.x;
                            startY = monitor.y;
                        }
                        onDragMoved: (deltaX, deltaY) => rootDisplaysPanel.service.dragTo(modelData, startX + deltaX / canvas.ratio, startY + deltaY / canvas.ratio)
                        onDragFinished: canvas.dragBounds = null
                    }
                }
            }

            Row {
                id: offRow

                visible: rootDisplaysPanel.service.offNames.length > 0
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    bottom: parent.bottom
                    bottomMargin: rootDisplaysPanel.t.panelPadding
                }
                spacing: rootDisplaysPanel.t.offRowSpacing

                Repeater {
                    model: rootDisplaysPanel.service.offNames

                    DisplaysMonitorCard {
                        required property string modelData

                        theme: rootDisplaysPanel.theme
                        monitor: rootDisplaysPanel.service.draft.find(item => item.name === modelData) || { name: modelData, label: "", enabled: false, logicalWidth: 16, logicalHeight: 10, pixelWidth: 0, pixelHeight: 0 }
                        selected: rootDisplaysPanel.selected !== null && rootDisplaysPanel.selected.name === modelData
                        height: rootDisplaysPanel.t.offCardHeight
                        width: height * monitor.logicalWidth / monitor.logicalHeight
                        onClicked: rootDisplaysPanel.selectedName = modelData
                    }
                }
            }
        }
    }
}
