import QtQuick
import QtQuick.Effects

// F1: the keys of a page on a pane of glass, over that page. The page goes soft behind it:
// give the item under the pane `layer.enabled: help.showing` and `layer.effect: help.soften`.
// It holds the keyboard while it is open, and gives it back to whoever had it.
//
// `columns` is a list of columns, each a list of {title (optional), rows: [[[key, ...], what it does]]}.
// `st` needs the glass colours of QyGlass, and textColor, dimColor, faintColor, accentColor.
Item {
    id: rootQyHelp

    required property QtObject st
    property string title: ""
    property var columns: []
    property bool opened: false
    property real presence: opened ? 1 : 0
    readonly property bool showing: presence > 0
    property Item before: null

    readonly property Component soften: Component {
        MultiEffect {
            blurEnabled: true
            blurMax: 40
            blur: rootQyHelp.presence
            opacity: 1 - rootQyHelp.presence * 0.5
        }
    }

    function open() {
        if (opened)
            return;
        before = Window.activeFocusItem;
        opened = true;
        forceActiveFocus();
    }

    function close() {
        if (!opened)
            return;
        opened = false;
        // Let go first: a FocusScope around the help would hand the keyboard straight back to it.
        focus = false;
        if (before)
            before.forceActiveFocus();
        before = null;
    }

    // From the first moment: what is not visible cannot take the keyboard.
    visible: opened || showing

    Behavior on presence {
        NumberAnimation {
            duration: rootQyHelp.opened ? 320 : 200
            easing.type: Easing.OutCubic
        }
    }

    // Nothing below reacts while you read this.
    Keys.onPressed: event => {
        event.accepted = true;
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_F1)
            close();
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onClicked: rootQyHelp.close()
        onWheel: wheel => wheel.accepted = true
    }

    QyGlass {
        id: glass

        anchors.centerIn: parent
        width: content.width + 88
        height: content.height + 72
        radius: 28
        st: rootQyHelp.st
        opacity: rootQyHelp.presence
        // A small screen gets a smaller pane, not a cut one.
        scale: Math.min(1, (rootQyHelp.width - 40) / width, (rootQyHelp.height - 40) / height) * (0.96 + 0.04 * rootQyHelp.presence)

        Column {
            id: content

            anchors.centerIn: parent
            spacing: 26

            Text {
                visible: text.length > 0
                text: rootQyHelp.title
                textFormat: Text.PlainText
                color: rootQyHelp.st.textColor
                font.pixelSize: 26
                font.weight: Font.Light
            }

            Row {
                spacing: 56

                Repeater {
                    model: rootQyHelp.columns

                    Column {
                        required property var modelData

                        spacing: 24

                        Repeater {
                            model: parent.modelData

                            Column {
                                id: group

                                required property var modelData

                                spacing: 9

                                Text {
                                    visible: text.length > 0
                                    bottomPadding: 3
                                    text: group.modelData.title || ""
                                    textFormat: Text.PlainText
                                    color: rootQyHelp.st.accentColor
                                    font.pixelSize: 14
                                }

                                Repeater {
                                    model: group.modelData.rows

                                    Row {
                                        id: line

                                        required property var modelData

                                        spacing: 16

                                        Item {
                                            width: 132
                                            height: 26

                                            Row {
                                                anchors.right: parent.right
                                                spacing: 5

                                                Repeater {
                                                    model: line.modelData[0]

                                                    Rectangle {
                                                        required property string modelData

                                                        width: Math.max(height, cap.implicitWidth + 16)
                                                        height: 26
                                                        radius: 8
                                                        color: Qt.alpha(rootQyHelp.st.textColor, 0.08)
                                                        border.width: 1
                                                        border.color: rootQyHelp.st.glassRimColor

                                                        Text {
                                                            id: cap

                                                            anchors.centerIn: parent
                                                            text: parent.modelData
                                                            textFormat: Text.PlainText
                                                            color: rootQyHelp.st.textColor
                                                            font.pixelSize: 13
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            width: 270
                                            topPadding: 4
                                            text: line.modelData[1]
                                            textFormat: Text.PlainText
                                            wrapMode: Text.Wrap
                                            color: rootQyHelp.st.dimColor
                                            font.pixelSize: 15
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
