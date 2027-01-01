import QtQuick
import QtQuick.Effects

// Ctrl+/: every command behind one line of text, on a pane of smoked glass. What they are and
// do is in PlatenCommands; Qookbook has its own. The glass blurs `backdrop`, whatever lies under it at the moment.
Item {
    id: rootPlatenPalette

    required property QtObject pt
    required property QtObject commands
    required property Item backdrop
    // Where the pane stands. Its foot stays there while the list above the text field changes.
    required property real paneX
    required property real paneFoot
    // When no command has those words.
    property string nothing: "No sheet like that. Esc goes back to all commands."
    property bool shown: false
    // "" for all commands, "templates" for the list one of them opens.
    property string level: ""
    property int selected: 0
    readonly property var results: shown ? commands.find(input.text, level) : []
    readonly property var current: results[selected] || null
    readonly property alias query: input.text
    readonly property real paneWidth: Math.min(720, width - 40)

    signal chosen(var command)
    signal closed

    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: 120
        }
    }

    onResultsChanged: {
        if (selected >= results.length)
            selected = Math.max(0, results.length - 1);
    }

    function open() {
        enter("");
        shown = true;
        input.forceActiveFocus();
    }

    function close() {
        shown = false;
        closed();
    }

    function enter(name) {
        level = name;
        input.text = "";
        selected = 0;
        list.positionViewAtBeginning();
    }

    function select(index) {
        selected = Math.max(0, Math.min(index, results.length - 1));
        list.positionViewAtIndex(selected, ListView.Contain);
    }

    function take() {
        if (!current)
            return;
        if (current.level)
            enter(current.level);
        else
            chosen(current);
    }

    component Label: Text {
        color: rootPlatenPalette.pt.helpKeyColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: 18
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.22
    }
    MouseArea {
        anchors.fill: parent
        onClicked: rootPlatenPalette.close()
    }

    Item {
        id: glass

        // Blurred beyond the edges, so the rim is not darker than the middle.
        readonly property int spill: 48

        x: Math.round(rootPlatenPalette.paneX)
        y: Math.round(rootPlatenPalette.paneFoot - height)
        width: rootPlatenPalette.paneWidth
        height: list.y + list.height + 108
        transformOrigin: Item.Bottom
        scale: rootPlatenPalette.shown ? 1 : 0.97

        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        // Clicks between the rows stay here.
        MouseArea {
            anchors.fill: parent
        }
        RectangularShadow {
            anchors.fill: parent
            radius: 20
            blur: 60
            offset: Qt.vector2d(0, 18)
            color: Qt.rgba(0, 0, 0, 0.55)
        }
        ShaderEffectSource {
            id: behind

            anchors.fill: parent
            anchors.margins: -glass.spill
            visible: false
            sourceItem: rootPlatenPalette.visible ? rootPlatenPalette.backdrop : null
            sourceRect: Qt.rect(glass.x - glass.spill - rootPlatenPalette.backdrop.x, glass.y - glass.spill - rootPlatenPalette.backdrop.y, width, height)
            // Half the pixels: it gets blurred anyway.
            textureSize: Qt.size(Math.ceil(width / 2), Math.ceil(height / 2))
        }
        Item {
            id: shape

            anchors.fill: behind
            visible: false
            layer.enabled: true

            Rectangle {
                anchors.fill: parent
                anchors.margins: glass.spill
                radius: 20
            }
        }
        MultiEffect {
            anchors.fill: behind
            source: behind
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 48
            saturation: 0.35
            maskEnabled: true
            maskSource: shape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
        Rectangle {
            anchors.fill: parent
            radius: 20
            border.color: Qt.rgba(1, 0.96, 0.88, 0.26)
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0.2, 0.18, 0.16, 0.48) }
                GradientStop { position: 1; color: Qt.rgba(0.09, 0.08, 0.07, 0.66) }
            }
        }
        // Light caught by the upper edge.
        Rectangle {
            x: 20
            y: 1
            width: parent.width - 40
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.35; color: Qt.rgba(1, 0.97, 0.9, 0.6) }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        Label {
            id: crumb

            x: 28
            y: input.y
            height: 40
            visible: rootPlatenPalette.level.length > 0
            color: rootPlatenPalette.pt.helpTextColor
            text: "New note  ›"
        }
        TextInput {
            id: input

            x: crumb.visible ? crumb.x + crumb.width + 12 : 28
            y: parent.height - 86
            width: parent.width - x - 28
            height: 40
            clip: true
            verticalAlignment: TextInput.AlignVCenter
            color: rootPlatenPalette.pt.helpKeyColor
            selectionColor: rootPlatenPalette.pt.printSpotColor
            font.family: rootPlatenPalette.pt.fontFamily
            font.pixelSize: 25

            onTextChanged: rootPlatenPalette.select(0)

            Keys.onPressed: event => {
                const palette = rootPlatenPalette;
                const count = palette.results.length;

                event.accepted = true;
                if (event.key === Qt.Key_Escape || (event.key === Qt.Key_Backspace && text.length === 0)) {
                    if (palette.level)
                        palette.enter("");
                    else if (event.key === Qt.Key_Escape)
                        palette.close();
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    palette.take();
                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                    palette.select((palette.selected + 1) % Math.max(1, count));
                } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                    palette.select((palette.selected + count - 1) % Math.max(1, count));
                } else if (event.key === Qt.Key_PageDown) {
                    palette.select(palette.selected + 8);
                } else if (event.key === Qt.Key_PageUp) {
                    palette.select(palette.selected - 8);
                } else {
                    event.accepted = false;
                }
            }

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: input.text.length === 0
                color: rootPlatenPalette.pt.helpTextColor
                opacity: 0.8
                font: input.font
                text: rootPlatenPalette.level ? "Which sheet?" : "What do you want to do?"
            }
        }
        Rectangle {
            y: parent.height - 98
            width: parent.width
            height: 1
            color: Qt.rgba(1, 0.96, 0.88, 0.14)
        }

        ListView {
            id: list

            x: 12
            y: 12
            width: parent.width - 24
            height: Math.min(Math.max(44, contentHeight), 520, Math.max(132, rootPlatenPalette.paneFoot - rootPlatenPalette.pt.cardGap - 120))
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Few enough to keep, and then every height is known.
            cacheBuffer: 4000
            model: rootPlatenPalette.results

            delegate: Item {
                id: row

                required property var modelData
                required property int index
                readonly property bool isSelected: index === rootPlatenPalette.selected
                readonly property bool isFirst: input.text.length === 0 && (index === 0 || (rootPlatenPalette.results[index - 1] || {}).group !== modelData.group)

                width: list.width
                height: isFirst ? 78 : 44

                Label {
                    x: 16
                    y: 8
                    visible: row.isFirst
                    color: rootPlatenPalette.pt.helpTextColor
                    font.family: rootPlatenPalette.pt.calendarCapsFamily
                    font.pixelSize: 17
                    font.letterSpacing: 2
                    text: row.modelData.group.toUpperCase()
                }

                Rectangle {
                    y: row.height - 44
                    width: parent.width
                    height: 44
                    radius: 11
                    color: row.isSelected ? Qt.rgba(1, 0.96, 0.88, 0.15) : mouse.containsMouse ? Qt.rgba(1, 0.96, 0.88, 0.06) : "transparent"
                    border.width: row.isSelected ? 1 : 0
                    border.color: Qt.rgba(1, 0.96, 0.88, 0.16)

                    Label {
                        x: 14
                        width: 24
                        height: parent.height
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideNone
                        color: row.isSelected ? "#ff8a66" : rootPlatenPalette.pt.helpTextColor
                        font.pixelSize: 20
                        text: row.modelData.icon
                    }
                    Label {
                        x: 52
                        width: hints.x - x - 12
                        height: parent.height
                        text: row.modelData.title
                    }
                    Row {
                        id: hints

                        x: parent.width - width - 14
                        height: parent.height
                        spacing: 5

                        Label {
                            height: parent.height
                            rightPadding: row.modelData.keys ? 10 : 0
                            visible: text.length > 0
                            color: rootPlatenPalette.pt.helpTextColor
                            font.pixelSize: 15
                            text: row.modelData.detail || ""
                        }
                        Repeater {
                            model: row.modelData.keys ? row.modelData.keys.split("+") : []

                            Rectangle {
                                required property string modelData

                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(26, cap.implicitWidth + 14)
                                height: 25
                                radius: 6
                                color: Qt.rgba(1, 0.96, 0.88, 0.1)
                                border.color: Qt.rgba(1, 0.96, 0.88, 0.18)

                                Label {
                                    id: cap

                                    anchors.centerIn: parent
                                    font.pixelSize: 13
                                    text: parent.modelData
                                }
                            }
                        }
                    }
                    MouseArea {
                        id: mouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            rootPlatenPalette.select(row.index);
                            rootPlatenPalette.take();
                        }
                    }
                }
            }
        }
        Label {
            x: 28
            y: list.y
            height: 44
            visible: rootPlatenPalette.shown && rootPlatenPalette.results.length === 0
            color: rootPlatenPalette.pt.helpTextColor
            text: rootPlatenPalette.nothing
        }
        Label {
            x: 28
            y: parent.height - 38
            width: parent.width - 56
            color: rootPlatenPalette.pt.helpTextColor
            font.pixelSize: 14
            text: (rootPlatenPalette.current && rootPlatenPalette.current.stays ? "Enter changes it and stays here" : "Enter does it") + "  ·  ↑ ↓  ·  Esc " + (rootPlatenPalette.level ? "goes back" : "closes")
        }
    }
}
