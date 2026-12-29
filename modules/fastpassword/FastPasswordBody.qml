import QtQuick
import "../../components" as Components

// Everything Fast Password shows, without the frame: how many entries each vault has, the
// list, and the note card that pushes the list aside while a note is read.
Item {
    id: rootFastPasswordBody

    required property QtObject theme
    required property QtObject service
    required property Components.QreepEntrance entrance

    signal closeRequested
    signal entryActivated(int index)

    readonly property QtObject ft: theme.modules.fastPassword
    readonly property bool noteShown: service.noteOpen || service.noteLoading
    readonly property var selectedEntry: service.entryAt(service.selectedIndex)

    function focusSearch() {
        searchInput.forceActiveFocus();
    }

    // The note could not be read, or it is gone: back to where typing works.
    onNoteShownChanged: {
        if (!noteShown)
            focusSearch();
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        // First the note, then the page.
        onActivated: {
            if (rootFastPasswordBody.noteShown)
                rootFastPasswordBody.service.clearNote();
            else
                rootFastPasswordBody.closeRequested();
        }
    }

    Column {
        id: page

        anchors.centerIn: parent
        spacing: rootFastPasswordBody.ft.pageGap
        scale: Math.min(1, (rootFastPasswordBody.width - rootFastPasswordBody.ft.pageMargin * 2) / implicitWidth, (rootFastPasswordBody.height - rootFastPasswordBody.ft.pageMargin * 2) / implicitHeight)

        // One count per vault. Click it to list only that one.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: rootFastPasswordBody.ft.numberGap

                Repeater {
                    model: rootFastPasswordBody.service.sources

                    Column {
                        id: number

                        required property var modelData
                        required property int index

                        readonly property bool active: rootFastPasswordBody.service.activeSource === modelData.source

                        opacity: rootFastPasswordBody.entrance.shown(Math.min(index, 3))
                        transform: Translate {
                            y: -rootFastPasswordBody.entrance.rise(Math.min(number.index, 3)) / 2
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: rootFastPasswordBody.entrance.count(number.modelData.count, Math.min(number.index, 3))
                            color: number.active ? rootFastPasswordBody.ft.accentColor : numberMouse.containsMouse ? rootFastPasswordBody.ft.textColor : rootFastPasswordBody.ft.dimColor
                            font.pixelSize: rootFastPasswordBody.ft.numberPixelSize
                            font.weight: Font.Light

                            // The whole count: the number and, by the margin, its name under it.
                            MouseArea {
                                id: numberMouse

                                anchors.fill: parent
                                anchors.margins: -12
                                anchors.bottomMargin: -36
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    rootFastPasswordBody.service.activeSource = number.modelData.source;
                                    rootFastPasswordBody.focusSearch();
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
                            text: number.modelData.label
                            color: rootFastPasswordBody.ft.dimColor
                            font.pixelSize: rootFastPasswordBody.ft.captionPixelSize
                        }

                        // The chosen one wears a small mark under its name.
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: number.active ? 22 : 0
                            height: 3
                            radius: 1.5
                            color: rootFastPasswordBody.ft.accentColor

                            Behavior on width {
                                NumberAnimation {
                                    duration: 240
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }
                }
            }

            // Keeps its line when there is nothing to say, so the page does not jump.
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: rootFastPasswordBody.ft.listCardWidth
                height: 18
                horizontalAlignment: Text.AlignHCenter
                opacity: rootFastPasswordBody.entrance.shown(3)
                text: rootFastPasswordBody.statusText()
                textFormat: Text.PlainText
                color: rootFastPasswordBody.service.error.length > 0 ? rootFastPasswordBody.ft.errorColor : rootFastPasswordBody.ft.faintColor
                font.pixelSize: rootFastPasswordBody.ft.smallPixelSize
                elide: Text.ElideRight
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter

            // --- the list -------------------------------------------------------------
            Rectangle {
                width: rootFastPasswordBody.ft.listCardWidth
                height: rootFastPasswordBody.ft.cardHeight
                radius: rootFastPasswordBody.ft.radius
                color: rootFastPasswordBody.ft.cardColor
                border.width: 1
                border.color: rootFastPasswordBody.ft.borderColor
                opacity: rootFastPasswordBody.entrance.shown(4)
                scale: rootFastPasswordBody.entrance.scale(4)
                transform: Translate {
                    y: rootFastPasswordBody.entrance.rise(4)
                }

                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    id: listTop

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: rootFastPasswordBody.ft.padding
                    spacing: 14

                    Item {
                        width: parent.width
                        height: 18

                        Text {
                            text: "PASSWORDS"
                            color: rootFastPasswordBody.ft.dimColor
                            font.pixelSize: rootFastPasswordBody.ft.headingPixelSize
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.5
                        }

                        Text {
                            anchors.right: parent.right
                            text: rootFastPasswordBody.service.filteredEntries.length + " shown"
                            color: rootFastPasswordBody.ft.faintColor
                            font.pixelSize: rootFastPasswordBody.ft.smallPixelSize
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: rootFastPasswordBody.ft.searchHeight
                        radius: height / 2
                        color: rootFastPasswordBody.ft.fieldColor
                        border.width: 1
                        border.color: searchInput.activeFocus ? Qt.alpha(rootFastPasswordBody.ft.accentColor, 0.6) : rootFastPasswordBody.ft.borderColor

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 18
                            visible: searchInput.text.length === 0
                            text: "type to filter by name or vault"
                            color: rootFastPasswordBody.ft.faintColor
                            font.pixelSize: rootFastPasswordBody.ft.smallPixelSize
                        }

                        TextInput {
                            id: searchInput

                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            text: rootFastPasswordBody.service.searchText
                            color: rootFastPasswordBody.ft.textColor
                            selectionColor: Qt.alpha(rootFastPasswordBody.ft.accentColor, 0.4)
                            font.pixelSize: rootFastPasswordBody.ft.bodyPixelSize
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true

                            onTextEdited: rootFastPasswordBody.service.searchText = text

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                                    list.forceActiveFocus();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    rootFastPasswordBody.entryActivated(rootFastPasswordBody.service.selectedIndex);
                                    event.accepted = true;
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: list
                    visible: rootFastPasswordBody.service.filteredEntries.length === 0 && rootFastPasswordBody.service.error.length === 0
                    width: list.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: rootFastPasswordBody.emptyText()
                    color: rootFastPasswordBody.ft.faintColor
                    font.pixelSize: rootFastPasswordBody.ft.bodyPixelSize
                }

                ListView {
                    id: list

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: listTop.bottom
                    anchors.bottom: parent.bottom
                    anchors.margins: rootFastPasswordBody.ft.padding - 10
                    anchors.topMargin: 12
                    model: rootFastPasswordBody.service.filteredEntries
                    currentIndex: rootFastPasswordBody.service.selectedIndex
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    highlightFollowsCurrentItem: false

                    onCurrentIndexChanged: rootFastPasswordBody.service.setSelection(currentIndex)

                    // One shape that glides to the chosen row.
                    highlight: Components.QyGlide {
                        tokens: rootFastPasswordBody.ft
                        width: list.width
                        rowHeight: rootFastPasswordBody.ft.rowHeight
                        targetY: list.currentItem ? list.currentItem.y : 0
                        visible: list.currentIndex >= 0
                    }

                    delegate: FastPasswordRow {
                        required property var modelData
                        required property int index

                        ft: rootFastPasswordBody.ft
                        iconFontFamily: rootFastPasswordBody.theme.iconFontFamily
                        entry: modelData
                        selected: rootFastPasswordBody.service.selectedIndex === index

                        onClicked: {
                            rootFastPasswordBody.service.setSelection(index);
                            rootFastPasswordBody.entryActivated(index);
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            rootFastPasswordBody.entryActivated(rootFastPasswordBody.service.selectedIndex);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            if (rootFastPasswordBody.service.selectedIndex <= 0)
                                searchInput.forceActiveFocus();
                            else
                                rootFastPasswordBody.service.moveSelection(-1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            rootFastPasswordBody.service.moveSelection(1);
                            event.accepted = true;
                        } else if (event.text && event.text.length === 1 && event.text >= " ") {
                            searchInput.forceActiveFocus();
                            searchInput.insert(searchInput.cursorPosition, event.text);
                            rootFastPasswordBody.service.searchText = searchInput.text;
                            event.accepted = true;
                        }
                    }
                }
            }

            // --- the note --------------------------------------------------------------
            // Grows out from behind the list, which moves aside for it.
            Item {
                id: noteSpace

                property real reveal: rootFastPasswordBody.noteShown ? 1 : 0

                width: (rootFastPasswordBody.ft.gap + rootFastPasswordBody.ft.noteCardWidth) * reveal
                height: rootFastPasswordBody.ft.cardHeight
                visible: reveal > 0
                opacity: rootFastPasswordBody.entrance.shown(5)

                Behavior on reveal {
                    NumberAnimation {
                        duration: rootFastPasswordBody.ft.noteDuration
                        easing.type: Easing.OutCubic
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    width: rootFastPasswordBody.ft.noteCardWidth * noteSpace.reveal
                    height: parent.height
                    radius: Math.min(rootFastPasswordBody.ft.radius, width / 2)
                    color: rootFastPasswordBody.ft.cardColor
                    border.width: 1
                    border.color: rootFastPasswordBody.ft.borderColor
                    clip: true

                    MouseArea {
                        anchors.fill: parent
                    }

                    // Keeps its full width while the card grows, so the text does not rewrap.
                    Item {
                        x: rootFastPasswordBody.ft.padding
                        y: rootFastPasswordBody.ft.padding
                        width: rootFastPasswordBody.ft.noteCardWidth - rootFastPasswordBody.ft.padding * 2
                        height: parent.height - rootFastPasswordBody.ft.padding * 2
                        opacity: noteSpace.reveal

                        Text {
                            id: noteName

                            width: parent.width
                            text: rootFastPasswordBody.service.noteLabel
                            textFormat: Text.PlainText
                            color: rootFastPasswordBody.ft.textColor
                            font.pixelSize: rootFastPasswordBody.ft.namePixelSize
                            font.weight: Font.Light
                            elide: Text.ElideRight
                        }

                        Text {
                            id: noteHint

                            anchors.top: noteName.bottom
                            anchors.topMargin: 6
                            text: rootFastPasswordBody.service.noteLoading ? "Reading the note…" : rootFastPasswordBody.service.status === "copied" ? "copied" : "select text, then Ctrl+C"
                            color: rootFastPasswordBody.service.status === "copied" ? rootFastPasswordBody.ft.accentColor : rootFastPasswordBody.ft.faintColor
                            font.pixelSize: rootFastPasswordBody.ft.smallPixelSize
                        }

                        FastPasswordNoteView {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: noteHint.bottom
                            anchors.topMargin: 18
                            anchors.bottom: parent.bottom
                            visible: rootFastPasswordBody.service.noteOpen
                            theme: rootFastPasswordBody.theme
                            service: rootFastPasswordBody.service

                            onIdleTimeout: rootFastPasswordBody.closeRequested()
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootFastPasswordBody.entrance.shown(6)
            text: rootFastPasswordBody.noteShown ? "Ctrl+A select all   Ctrl+C copy   Esc close the note" : "↑↓ choose   type to filter   Enter " + (rootFastPasswordBody.selectedEntry && rootFastPasswordBody.selectedEntry.kind === "note" ? "read the note" : "copy") + "   Esc close"
            color: rootFastPasswordBody.ft.faintColor
            font.pixelSize: rootFastPasswordBody.ft.smallPixelSize
        }
    }

    // --- wording ------------------------------------------------------------------------
    function statusText() {
        if (service.error.length > 0)
            return service.error;
        if (service.authenticating)
            return "waiting for authentication";
        if (service.copying)
            return "copying";
        return "";
    }

    function emptyText() {
        if (service.loading)
            return "Reading the list…";
        if (service.entries.length === 0)
            return "No entries yet. Add them to ~/.config/qreep/fast-password.json.";
        return "Nothing here with this filter.";
    }
}
