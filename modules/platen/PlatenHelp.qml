import QtQuick

// F1: every key on one card. A key that is added to PlatenDesk or PlatenView goes here too.
Rectangle {
    id: rootPlatenHelp

    required property QtObject pt
    property bool shown: false
    readonly property var groups: [
        [
            { title: "NOTE", keys: [["Esc  Ctrl+Enter", "save to Logseq, close"], ["Shift+Esc", "close, keep as a draft"], ["Ctrl+D", "your drafts"], ["Ctrl+J", "journal page, and back"], ["Ctrl+Shift+J", "move the note there"], ["Alt+PgUp  PgDn", "older, newer note"], ["F7", "find a template"], ["Ctrl+B", "your books"]] },
            { title: "ANYWHERE", keys: [["Super+I", "new note"], ["Super+Ctrl+I", "project note"], ["Super+Ctrl+B", "book note"], ["Super+Alt+B", "your books"], ["Super+Shift+I", "last note"], ["Super+Shift+J", "journal page"]] },
            { title: "HELP", keys: [["Ctrl+/", "find any command"], ["F1", "show or hide this"]] }
        ],
        [
            { title: "WRITING", keys: [["Ctrl+← →", "move by word"], ["Home  End", "start, end of the line"], ["Ctrl+Home  End", "start, end of the note"], ["PgUp  PgDn", "ten lines up, down"], ["Shift+move", "select"], ["Ctrl+A", "select all"], ["Ctrl+Backspace", "delete the word before"], ["Ctrl+Delete", "delete the word after"], ["Ctrl+Z", "undo"], ["Ctrl+Shift+Z", "redo"], ["Ctrl+C  X  V", "copy, cut, paste"]] }
        ],
        [
            { title: "LOOK", keys: [["F2", "lamp on, off"], ["F3", "paper: cream or dark, five kinds"], ["F4", "cursor: red mark, metal, none"], ["F5  F6", "unlit paper darker, brighter"], ["F8", "calendar language"], ["F9", "sound: typewriter, wayvibes, off"], ["Ctrl+PgDn  PgUp", "fewer, more lit lines"], ["Alt+← →", "cone narrower, wider"], ["Alt+↓ ↑", "cone shorter, longer"]] }
        ]
    ]

    width: columns.width + 80
    height: columns.height + 72
    radius: 14
    color: pt.helpColor
    border.color: pt.helpLineColor
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: rootPlatenHelp.pt.fadeDuration
        }
    }

    Row {
        id: columns

        x: 40
        y: 36
        spacing: 52

        Repeater {
            model: rootPlatenHelp.groups

            Column {
                id: column

                required property var modelData

                spacing: 26

                Repeater {
                    model: column.modelData

                    Column {
                        id: group

                        required property var modelData

                        spacing: 9

                        Text {
                            text: group.modelData.title
                            color: rootPlatenHelp.pt.printSpotColor
                            font.family: rootPlatenHelp.pt.calendarCapsFamily
                            font.pixelSize: 28
                            font.letterSpacing: 3
                        }

                        Repeater {
                            model: group.modelData.keys

                            Row {
                                id: entry

                                required property var modelData

                                spacing: 14

                                Text {
                                    width: 158
                                    text: entry.modelData[0]
                                    color: rootPlatenHelp.pt.helpKeyColor
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                Text {
                                    text: entry.modelData[1]
                                    color: rootPlatenHelp.pt.helpTextColor
                                    font.pixelSize: 16
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
