import QtQuick
import Quickshell
import "../../components" as Components

FloatingWindow {
    id: rootQyuiPanel

    required property QtObject theme
    property var bar: null
    property var schedule: null
    readonly property QtObject t: theme.modules.qyui
    readonly property QtObject config: theme.config
    property string currentPage: "bar"
    readonly property var pages: catalog.pages
    readonly property var page: pages.find(item => item.id === currentPage) || pages[0]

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

        Item {
            id: header

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootQyuiPanel.t.panelPadding
            }
            height: rootQyuiPanel.t.buttonHeight

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "QyUI"
                color: rootQyuiPanel.t.primaryTextColor
                font.pixelSize: rootQyuiPanel.t.titlePixelSize
                font.bold: true
            }

            Components.QyButton {
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                tokens: rootQyuiPanel.t
                icon: "󰈮"
                text: "Open settings.json"
                onClicked: Quickshell.execDetached(rootQyuiPanel.t.editCommand.concat([rootQyuiPanel.config.path]))
            }
        }

        Rectangle {
            id: banner

            anchors {
                left: parent.left
                right: parent.right
                top: header.bottom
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

        Column {
            id: rail

            anchors {
                left: parent.left
                top: banner.bottom
                margins: rootQyuiPanel.t.panelPadding
            }
            width: rootQyuiPanel.t.railWidth
            spacing: rootQyuiPanel.t.cardSpacing

            Repeater {
                model: rootQyuiPanel.pages

                Rectangle {
                    id: railItem

                    required property var modelData
                    readonly property bool active: rootQyuiPanel.page.id === modelData.id

                    width: rail.width
                    height: rootQyuiPanel.t.railItemHeight
                    radius: rootQyuiPanel.t.controlRadius
                    color: active ? rootQyuiPanel.t.selectedColor : (railMouse.containsMouse ? rootQyuiPanel.t.hoverColor : "transparent")

                    Text {
                        anchors {
                            left: parent.left
                            leftMargin: rootQyuiPanel.t.cardPadding
                            verticalCenter: parent.verticalCenter
                        }
                        text: railItem.modelData.icon + "   " + railItem.modelData.label
                        color: railItem.active ? rootQyuiPanel.t.accentColor : rootQyuiPanel.t.primaryTextColor
                        font.family: rootQyuiPanel.t.iconFontFamily
                        font.pixelSize: rootQyuiPanel.t.bodyPixelSize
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

        // Only the open page exists, so only its keyboard shortcuts are live.
        Loader {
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
                bar: rootQyuiPanel.bar
            }
        }

        Component {
            id: schedulePage

            QyuiSchedulePage {
                theme: rootQyuiPanel.theme
                schedule: rootQyuiPanel.schedule
            }
        }

        Component {
            id: settingsPage

            QyuiSettingsPage {
                theme: rootQyuiPanel.theme
                rows: rootQyuiPanel.page.rows
            }
        }
    }
}
