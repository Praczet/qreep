import QtQuick
import Quickshell

// One normal Hyprland window for every task, so changing game does not forget
// where you put it. Ctrl+1-3 or the tabs switch.
FloatingWindow {
    id: rootHabloWindow

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    required property string task
    property string interfaceLanguage: "fr"

    signal closeRequested
    signal interfaceToggled
    signal taskRequested(string task)

    readonly property QtObject st: theme.modules.hablo
    readonly property var tabs: ["hangman", "puzzle", "cover"]

    title: "Qreep Hablo"
    implicitWidth: st.windowWidth
    implicitHeight: st.windowHeight
    visible: panelOpen
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: rootHabloWindow.closeRequested()

    Repeater {
        model: rootHabloWindow.tabs

        Item {
            id: tabShortcut

            required property string modelData
            required property int index

            Shortcut {
                sequence: "Ctrl+" + (tabShortcut.index + 1)
                context: Qt.WindowShortcut
                onActivated: rootHabloWindow.taskRequested(tabShortcut.modelData)
            }
        }
    }

    Component {
        id: hangmanPanel

        HabloHangmanPanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
            onInterfaceToggled: rootHabloWindow.interfaceToggled()
        }
    }

    Component {
        id: puzzlePanel

        HabloPuzzlePanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
            onInterfaceToggled: rootHabloWindow.interfaceToggled()
        }
    }

    Component {
        id: coverPanel

        HabloPanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
            onInterfaceToggled: rootHabloWindow.interfaceToggled()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: rootHabloWindow.st.panelColor

        Item {
            id: tabBar

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: rootHabloWindow.st.panelPadding
                rightMargin: rootHabloWindow.st.panelPadding
                topMargin: rootHabloWindow.st.sectionSpacing
            }
            height: rootHabloWindow.st.languageButtonHeight

            Row {
                anchors.left: parent.left
                spacing: rootHabloWindow.st.accentKeySpacing

                Repeater {
                    model: rootHabloWindow.tabs

                    Rectangle {
                        id: tabButton

                        required property string modelData
                        required property int index
                        readonly property bool active: rootHabloWindow.task === modelData

                        width: rootHabloWindow.st.tabWidth
                        height: rootHabloWindow.st.languageButtonHeight
                        radius: rootHabloWindow.st.controlRadius
                        color: active ? rootHabloWindow.st.levelActiveColor : tabHover.hovered ? rootHabloWindow.st.hoverColor : "transparent"
                        border.width: 1
                        border.color: active ? rootHabloWindow.st.accentColor : rootHabloWindow.st.borderColor

                        HoverHandler {
                            id: tabHover

                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: rootHabloWindow.taskRequested(tabButton.modelData)
                        }

                        Text {
                            anchors.centerIn: parent
                            text: rootHabloWindow.service.ui(rootHabloWindow.interfaceLanguage, tabButton.modelData)
                            color: tabButton.active ? rootHabloWindow.st.accentColor : rootHabloWindow.st.secondaryTextColor
                            font.pixelSize: rootHabloWindow.st.headerPixelSize
                        }
                    }
                }
            }
        }

        Loader {
            anchors {
                left: parent.left
                right: parent.right
                top: tabBar.bottom
                bottom: parent.bottom
            }
            focus: true
            sourceComponent: ({
                    hangman: hangmanPanel,
                    puzzle: puzzlePanel,
                    cover: coverPanel
                })[rootHabloWindow.task] || puzzlePanel
            onLoaded: item.forceActiveFocus()
        }
    }
}
