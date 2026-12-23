import QtQuick
import Quickshell
import "../../components" as Components

// Everything QyUI shows. QyuiWindow and QyuiPanel (the full-screen page) are only
// frames around it; Ctrl+Enter asks the controller to swap them.
Item {
    id: rootQyuiBody

    required property QtObject theme
    property var bar: null
    property var schedule: null
    readonly property QtObject t: theme.modules.qyuiLook
    readonly property QtObject config: theme.config
    property string currentPage: "bar"
    readonly property var pages: catalog.pages
    readonly property var page: pages.find(item => item.id === currentPage) || pages[0]

    // False while the full-screen page leaves.
    property bool shown: true
    readonly property bool windowed: t.mode === "window"

    // The frame arrives and leaves once. A window is animated by Hyprland instead.
    property real framePresence: windowed ? 1 : 0
    readonly property Components.QreepEntrance frameEntrance: Components.QreepEntrance {
        presence: rootQyuiBody.framePresence
        leaving: !rootQyuiBody.shown
        slots: 4
    }

    // Each settings page arrives anew.
    property real presence: 0
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootQyuiBody.presence
        leaving: !rootQyuiBody.shown
        slots: 4
    }

    signal modeToggleRequested
    signal closeRequested
    signal pageRequested(string page)

    function pageBy(step) {
        const index = pages.indexOf(page);

        pageRequested(pages[(index + step + pages.length) % pages.length].id);
    }

    QyuiCatalog {
        id: catalog

        theme: rootQyuiBody.theme
    }

    onCurrentPageChanged: {
        presence = 0;
        arrive.restart();
    }
    onShownChanged: {
        arrive.stop();
        leave.stop();
        (shown ? arrive : leave).start();
    }

    ParallelAnimation {
        id: arrive

        running: true

        NumberAnimation {
            target: rootQyuiBody
            property: "presence"
            to: 1
            duration: rootQyuiBody.t.enterDuration
        }

        NumberAnimation {
            target: rootQyuiBody
            property: "framePresence"
            to: 1
            duration: rootQyuiBody.t.enterDuration
        }
    }

    NumberAnimation {
        id: leave

        target: rootQyuiBody
        properties: "presence,framePresence"
        to: 0
        duration: rootQyuiBody.t.exitDuration
    }

    // An editor opens behind a full-screen page, so the page makes room for it.
    function edit(path) {
        Quickshell.execDetached(t.editCommand.concat([path]));
        if (!windowed)
            closeRequested();
    }

    Shortcut {
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        context: Qt.WindowShortcut
        onActivated: rootQyuiBody.modeToggleRequested()
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: rootQyuiBody.closeRequested()
    }

    Shortcut {
        sequence: "Tab"
        context: Qt.WindowShortcut
        onActivated: rootQyuiBody.pageBy(1)
    }

    Shortcut {
        sequence: "Backtab"
        context: Qt.WindowShortcut
        onActivated: rootQyuiBody.pageBy(-1)
    }

    Rectangle {
        anchors.fill: parent
        radius: rootQyuiBody.t.panelRadius
        color: rootQyuiBody.windowed ? rootQyuiBody.t.panelColor : "transparent"
        border.width: rootQyuiBody.windowed ? 1 : 0
        border.color: rootQyuiBody.t.borderColor

        Rectangle {
            id: banner

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootQyuiBody.config.fileBroken ? rootQyuiBody.t.panelPadding : 0
            }
            height: rootQyuiBody.config.fileBroken ? rootQyuiBody.t.bannerHeight : 0
            visible: rootQyuiBody.config.fileBroken
            radius: rootQyuiBody.t.controlRadius
            color: rootQyuiBody.t.bannerColor
            border.width: 1
            border.color: rootQyuiBody.t.errorColor

            Text {
                anchors.centerIn: parent
                text: "settings.json is not valid JSON. Nothing here will save until the file is fixed."
                color: rootQyuiBody.t.primaryTextColor
                font.pixelSize: rootQyuiBody.t.bodyPixelSize
            }
        }

        Item {
            id: rail

            anchors {
                left: parent.left
                top: banner.bottom
                bottom: parent.bottom
                margins: rootQyuiBody.t.panelPadding
            }
            width: rootQyuiBody.t.railWidth
            opacity: rootQyuiBody.frameEntrance.shown(0)
            transform: Translate {
                y: rootQyuiBody.frameEntrance.rise(0)
            }

            // On the bare wallpaper the menu needs a card of its own.
            Rectangle {
                anchors {
                    fill: parent
                    margins: -12
                }
                visible: !rootQyuiBody.windowed
                radius: rootQyuiBody.t.columnRadius
                color: rootQyuiBody.t.columnColor
                border.width: 1
                border.color: rootQyuiBody.t.borderColor
            }

            Text {
                x: rootQyuiBody.t.cardPadding
                height: rootQyuiBody.t.headerHeight
                verticalAlignment: Text.AlignVCenter
                text: "QyUI"
                color: rootQyuiBody.t.faintTextColor
                font.pixelSize: rootQyuiBody.t.headingPixelSize
                font.weight: Font.DemiBold
            }

            Components.QyGlide {
                tokens: rootQyuiBody.t
                width: rail.width
                rowHeight: rootQyuiBody.t.railItemHeight
                targetY: railColumn.y + rootQyuiBody.pages.indexOf(rootQyuiBody.page) * rootQyuiBody.t.railItemHeight
            }

            Column {
                id: railColumn

                y: rootQyuiBody.t.headerHeight + rootQyuiBody.t.sectionSpacing
                width: parent.width

                Repeater {
                    model: rootQyuiBody.pages

                    Item {
                        id: railItem

                        required property var modelData
                        readonly property bool active: rootQyuiBody.page.id === modelData.id

                        width: rail.width
                        height: rootQyuiBody.t.railItemHeight

                        Text {
                            id: railIcon

                            anchors.verticalCenter: parent.verticalCenter
                            x: rootQyuiBody.t.cardPadding
                            width: rootQyuiBody.t.cardIconWidth
                            text: railItem.modelData.icon
                            color: railItem.active ? rootQyuiBody.t.accentColor : rootQyuiBody.t.secondaryTextColor
                            font.family: rootQyuiBody.t.iconFontFamily
                            font.pixelSize: rootQyuiBody.t.iconPixelSize
                        }

                        Text {
                            anchors {
                                left: railIcon.right
                                verticalCenter: parent.verticalCenter
                            }
                            text: railItem.modelData.label
                            color: railItem.active || railMouse.containsMouse ? rootQyuiBody.t.primaryTextColor : rootQyuiBody.t.secondaryTextColor
                            font.pixelSize: rootQyuiBody.t.bodyPixelSize + 1
                            font.weight: railItem.active ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            id: railMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: rootQyuiBody.pageRequested(railItem.modelData.id)
                        }
                    }
                }
            }

            // The other frame, and the file behind all this for when a UI is too much.
            Column {
                x: rootQyuiBody.t.cardPadding
                anchors.bottom: parent.bottom

                Repeater {
                    model: [rootQyuiBody.windowed ? "⤢  Full screen" : "⤡  Window", "settings.json  ↗"]

                    Text {
                        id: railLink

                        required property string modelData
                        required property int index

                        height: rootQyuiBody.t.buttonHeight
                        verticalAlignment: Text.AlignVCenter
                        text: modelData
                        color: linkMouse.containsMouse ? rootQyuiBody.t.accentColor : rootQyuiBody.t.faintTextColor
                        font.pixelSize: rootQyuiBody.t.metaPixelSize + 1

                        MouseArea {
                            id: linkMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: railLink.index === 0 ? rootQyuiBody.modeToggleRequested() : rootQyuiBody.edit(rootQyuiBody.config.path)
                        }
                    }
                }
            }
        }

        // Pages keep their first headerHeight free on the left for this.
        Text {
            anchors {
                left: pageHost.left
                leftMargin: 4
                top: pageHost.top
            }
            height: rootQyuiBody.t.headerHeight
            verticalAlignment: Text.AlignVCenter
            text: rootQyuiBody.page.label
            color: rootQyuiBody.t.primaryTextColor
            opacity: rootQyuiBody.entrance.shown(0)
            font.pixelSize: rootQyuiBody.t.titlePixelSize
            font.weight: Font.DemiBold
        }

        // Only the open page exists, so only its keyboard shortcuts are live.
        Loader {
            id: pageHost

            anchors {
                left: rail.right
                right: parent.right
                top: banner.bottom
                bottom: parent.bottom
                margins: rootQyuiBody.t.panelPadding
            }
            sourceComponent: rootQyuiBody.page.kind === "schedule" ? schedulePage : (rootQyuiBody.page.rows ? settingsPage : barPage)
        }

        Component {
            id: barPage

            QyuiBarPage {
                theme: rootQyuiBody.theme
                entrance: rootQyuiBody.entrance
                bar: rootQyuiBody.bar
            }
        }

        Component {
            id: schedulePage

            QyuiSchedulePage {
                theme: rootQyuiBody.theme
                entrance: rootQyuiBody.entrance
                schedule: rootQyuiBody.schedule
                onEditRequested: path => rootQyuiBody.edit(path)
            }
        }

        Component {
            id: settingsPage

            QyuiSettingsPage {
                theme: rootQyuiBody.theme
                entrance: rootQyuiBody.entrance
                rows: rootQyuiBody.page.rows
            }
        }
    }
}
