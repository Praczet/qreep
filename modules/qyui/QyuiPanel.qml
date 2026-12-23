import QtQuick
import Quickshell
import "../../components" as Components

FloatingWindow {
    id: rootQyuiPanel

    required property QtObject theme
    property var bar: null
    property var schedule: null
    readonly property QtObject t: theme.modules.qyuiLook
    readonly property QtObject config: theme.config
    property string currentPage: "bar"
    readonly property var pages: catalog.pages
    readonly property var page: pages.find(item => item.id === currentPage) || pages[0]

    // Each page arrives anew; the rail only once, with the window.
    property real presence: 0
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootQyuiPanel.presence
        slots: 4
    }

    signal closeRequested
    signal pageRequested(string page)

    function pageBy(step) {
        const index = pages.indexOf(page);

        pageRequested(pages[(index + step + pages.length) % pages.length].id);
    }

    QyuiCatalog {
        id: catalog

        theme: rootQyuiPanel.theme
    }

    title: "Qreep QyUI"
    implicitWidth: t.windowWidth
    implicitHeight: t.windowHeight
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: closeRequested()
    onCurrentPageChanged: arrive.restart()

    NumberAnimation {
        id: arrive

        target: rootQyuiPanel
        property: "presence"
        from: 0
        to: 1
        duration: rootQyuiPanel.t.enterDuration
        running: true
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: rootQyuiPanel.closeRequested()
    }

    Shortcut {
        sequence: "Tab"
        context: Qt.WindowShortcut
        onActivated: rootQyuiPanel.pageBy(1)
    }

    Shortcut {
        sequence: "Backtab"
        context: Qt.WindowShortcut
        onActivated: rootQyuiPanel.pageBy(-1)
    }

    Rectangle {
        anchors.fill: parent
        radius: rootQyuiPanel.t.panelRadius
        color: rootQyuiPanel.t.panelColor
        border.width: 1
        border.color: rootQyuiPanel.t.borderColor

        Rectangle {
            id: banner

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootQyuiPanel.config.fileBroken ? rootQyuiPanel.t.panelPadding : 0
            }
            height: rootQyuiPanel.config.fileBroken ? rootQyuiPanel.t.bannerHeight : 0
            visible: rootQyuiPanel.config.fileBroken
            radius: rootQyuiPanel.t.controlRadius
            color: rootQyuiPanel.t.bannerColor
            border.width: 1
            border.color: rootQyuiPanel.t.errorColor

            Text {
                anchors.centerIn: parent
                text: "settings.json is not valid JSON. Nothing here will save until the file is fixed."
                color: rootQyuiPanel.t.primaryTextColor
                font.pixelSize: rootQyuiPanel.t.bodyPixelSize
            }
        }

        Item {
            id: rail

            anchors {
                left: parent.left
                top: banner.bottom
                bottom: parent.bottom
                margins: rootQyuiPanel.t.panelPadding
            }
            width: rootQyuiPanel.t.railWidth

            Text {
                x: rootQyuiPanel.t.cardPadding
                height: rootQyuiPanel.t.headerHeight
                verticalAlignment: Text.AlignVCenter
                text: "QyUI"
                color: rootQyuiPanel.t.faintTextColor
                font.pixelSize: rootQyuiPanel.t.headingPixelSize
                font.weight: Font.DemiBold
            }

            QyuiGlide {
                tokens: rootQyuiPanel.t
                width: rail.width
                rowHeight: rootQyuiPanel.t.railItemHeight
                targetY: railColumn.y + rootQyuiPanel.pages.indexOf(rootQyuiPanel.page) * rootQyuiPanel.t.railItemHeight
            }

            Column {
                id: railColumn

                y: rootQyuiPanel.t.headerHeight + rootQyuiPanel.t.sectionSpacing
                width: parent.width

                Repeater {
                    model: rootQyuiPanel.pages

                    Item {
                        id: railItem

                        required property var modelData
                        readonly property bool active: rootQyuiPanel.page.id === modelData.id

                        width: rail.width
                        height: rootQyuiPanel.t.railItemHeight

                        Text {
                            id: railIcon

                            anchors.verticalCenter: parent.verticalCenter
                            x: rootQyuiPanel.t.cardPadding
                            width: rootQyuiPanel.t.cardIconWidth
                            text: railItem.modelData.icon
                            color: railItem.active ? rootQyuiPanel.t.accentColor : rootQyuiPanel.t.secondaryTextColor
                            font.family: rootQyuiPanel.t.iconFontFamily
                            font.pixelSize: rootQyuiPanel.t.iconPixelSize
                        }

                        Text {
                            anchors {
                                left: railIcon.right
                                verticalCenter: parent.verticalCenter
                            }
                            text: railItem.modelData.label
                            color: railItem.active || railMouse.containsMouse ? rootQyuiPanel.t.primaryTextColor : rootQyuiPanel.t.secondaryTextColor
                            font.pixelSize: rootQyuiPanel.t.bodyPixelSize + 1
                            font.weight: railItem.active ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            id: railMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: rootQyuiPanel.pageRequested(railItem.modelData.id)
                        }
                    }
                }
            }

            // The file behind all this, for when a window is too much.
            Text {
                x: rootQyuiPanel.t.cardPadding
                anchors.bottom: parent.bottom
                height: rootQyuiPanel.t.buttonHeight
                verticalAlignment: Text.AlignVCenter
                text: "settings.json  ↗"
                color: fileMouse.containsMouse ? rootQyuiPanel.t.accentColor : rootQyuiPanel.t.faintTextColor
                font.pixelSize: rootQyuiPanel.t.metaPixelSize + 1

                MouseArea {
                    id: fileMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(rootQyuiPanel.t.editCommand.concat([rootQyuiPanel.config.path]))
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
            height: rootQyuiPanel.t.headerHeight
            verticalAlignment: Text.AlignVCenter
            text: rootQyuiPanel.page.label
            color: rootQyuiPanel.t.primaryTextColor
            opacity: rootQyuiPanel.entrance.shown(0)
            font.pixelSize: rootQyuiPanel.t.titlePixelSize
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
                margins: rootQyuiPanel.t.panelPadding
            }
            sourceComponent: rootQyuiPanel.page.kind === "schedule" ? schedulePage : (rootQyuiPanel.page.rows ? settingsPage : barPage)
        }

        Component {
            id: barPage

            QyuiBarPage {
                theme: rootQyuiPanel.theme
                entrance: rootQyuiPanel.entrance
                bar: rootQyuiPanel.bar
            }
        }

        Component {
            id: schedulePage

            QyuiSchedulePage {
                theme: rootQyuiPanel.theme
                entrance: rootQyuiPanel.entrance
                schedule: rootQyuiPanel.schedule
            }
        }

        Component {
            id: settingsPage

            QyuiSettingsPage {
                theme: rootQyuiPanel.theme
                entrance: rootQyuiPanel.entrance
                rows: rootQyuiPanel.page.rows
            }
        }
    }
}
