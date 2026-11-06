import QtQuick
import Quickshell
import Quickshell.Wayland

// The picker: outputs, then inputs, one list for the keyboard. Up/Down move,
// Enter makes the row the default and closes, Space does it and stays,
// M opens pavucontrol, Escape or a click outside closes.
PanelWindow {
    id: rootSoundPanel

    required property QtObject theme
    required property QtObject service
    property bool panelOpen: false
    property bool presented: false
    property int selectedIndex: 0

    signal closeRequested
    signal mixerRequested

    readonly property QtObject st: theme.modules.sound
    // Re-read when PipeWire's devices or defaults change.
    readonly property var rows: {
        service.outputs;
        service.inputs;
        service.sink;
        service.source;

        const tag = kind => device => Object.assign({ kind: kind }, device);

        return service.devices("output").map(tag("output")).concat(service.devices("input").map(tag("input")));
    }
    readonly property var outputRows: rows.filter(row => row.kind === "output")
    readonly property var inputRows: rows.filter(row => row.kind === "input")

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    WlrLayershell.namespace: "qreep-blurred-sound"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: rootSoundPanel.panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Component.onCompleted: {
        const active = rows.findIndex(row => row.kind === "output" && row.active);

        selectedIndex = active >= 0 ? active : 0;
        enterTimer.start();
    }

    Timer {
        id: enterTimer

        interval: 16
        repeat: false
        onTriggered: rootSoundPanel.presented = true
    }

    function choose(index, close) {
        const row = rows[index];

        if (!row)
            return;

        selectedIndex = index;
        if (row.kind === "output")
            service.setOutput(row.id);
        else
            service.setInput(row.id);

        if (close)
            closeRequested();
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootSoundPanel.closeRequested()
    }

    Item {
        id: keyTarget

        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                rootSoundPanel.closeRequested();
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                rootSoundPanel.selectedIndex = (rootSoundPanel.selectedIndex + 1) % Math.max(1, rootSoundPanel.rows.length);
            } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                rootSoundPanel.selectedIndex = (rootSoundPanel.selectedIndex - 1 + rootSoundPanel.rows.length) % Math.max(1, rootSoundPanel.rows.length);
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                rootSoundPanel.choose(rootSoundPanel.selectedIndex, true);
            } else if (event.key === Qt.Key_Space) {
                rootSoundPanel.choose(rootSoundPanel.selectedIndex, false);
            } else if (event.key === Qt.Key_M) {
                rootSoundPanel.mixerRequested();
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    Rectangle {
        id: panel

        width: Math.min(rootSoundPanel.st.panelWidth, rootSoundPanel.width - rootSoundPanel.st.screenMargin * 2)
        height: content.implicitHeight + rootSoundPanel.st.panelPadding * 2
        anchors.centerIn: parent
        radius: rootSoundPanel.st.panelRadius
        color: rootSoundPanel.st.panelColor
        border.width: 1
        border.color: rootSoundPanel.st.borderColor
        opacity: rootSoundPanel.presented && rootSoundPanel.panelOpen ? 1 : 0
        scale: rootSoundPanel.presented && rootSoundPanel.panelOpen ? 1 : 0.97

        Behavior on opacity {
            NumberAnimation {
                duration: rootSoundPanel.st.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: rootSoundPanel.st.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        // Swallow clicks so only the backdrop closes.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootSoundPanel.st.panelPadding
            }
            spacing: rootSoundPanel.st.sectionSpacing

            Repeater {
                model: [
                    {
                        title: "Output",
                        kind: "output"
                    },
                    {
                        title: "Input",
                        kind: "input"
                    }
                ]

                Column {
                    id: section

                    required property var modelData
                    readonly property var sectionRows: modelData.kind === "output" ? rootSoundPanel.outputRows : rootSoundPanel.inputRows
                    readonly property int offset: modelData.kind === "output" ? 0 : rootSoundPanel.outputRows.length

                    width: parent.width
                    spacing: rootSoundPanel.st.rowSpacing

                    Text {
                        text: section.modelData.title
                        color: rootSoundPanel.st.secondaryTextColor
                        font.pixelSize: rootSoundPanel.st.sectionPixelSize
                        font.bold: true
                    }

                    Text {
                        visible: section.sectionRows.length === 0
                        text: "Nothing here. PipeWire may still be waking up."
                        color: rootSoundPanel.st.secondaryTextColor
                        font.pixelSize: rootSoundPanel.st.metaPixelSize
                    }

                    Repeater {
                        model: section.sectionRows

                        Rectangle {
                            id: row

                            required property var modelData
                            required property int index
                            readonly property int flatIndex: section.offset + index
                            readonly property bool selected: rootSoundPanel.selectedIndex === flatIndex

                            width: section.width
                            height: rootSoundPanel.st.rowHeight
                            radius: rootSoundPanel.st.controlRadius
                            color: selected ? rootSoundPanel.st.selectedColor : rowHover.hovered ? rootSoundPanel.st.hoverColor : "transparent"
                            border.width: selected ? 1 : 0
                            border.color: rootSoundPanel.st.focusBorderColor

                            HoverHandler {
                                id: rowHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped: rootSoundPanel.choose(row.flatIndex, false)
                            }

                            Row {
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: rootSoundPanel.st.rowPadding
                                    rightMargin: rootSoundPanel.st.rowPadding
                                }
                                spacing: rootSoundPanel.st.rowPadding

                                Image {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: rootSoundPanel.st.iconSize
                                    height: width
                                    sourceSize.width: width * 2
                                    sourceSize.height: height * 2
                                    source: Quickshell.iconPath(row.modelData.icon, true)
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - rootSoundPanel.st.iconSize - activeMark.width - rootSoundPanel.st.rowPadding * 2
                                    text: row.modelData.name
                                    elide: Text.ElideRight
                                    color: row.modelData.active ? rootSoundPanel.st.accentColor : rootSoundPanel.st.primaryTextColor
                                    font.pixelSize: rootSoundPanel.st.bodyPixelSize
                                    font.bold: row.modelData.active
                                }

                                Text {
                                    id: activeMark

                                    anchors.verticalCenter: parent.verticalCenter
                                    text: row.modelData.active ? rootSoundPanel.st.activeMarkIcon : ""
                                    color: rootSoundPanel.st.accentColor
                                    font.family: rootSoundPanel.theme.iconFontFamily
                                    font.pixelSize: rootSoundPanel.st.activeMarkPixelSize
                                }
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Enter: use and close · Space: use · M: mixer · Esc: close"
                color: rootSoundPanel.st.secondaryTextColor
                font.pixelSize: rootSoundPanel.st.metaPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }
    }
}
