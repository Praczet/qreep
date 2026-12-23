import QtQuick

// Ctrl+D: every note with text that Logseq does not have. Enter puts one on the paper,
// Ctrl+Enter saves it as it is, Delete throws it away and Ctrl+Z brings that back.
Rectangle {
    id: rootPlatenDrafts

    required property QtObject pt
    required property QtObject service
    required property QtObject templates
    property bool shown: false
    property real maxHeight: 900
    property int selected: 0
    property string message: ""
    property bool isError: false
    // Thrown away since the list was opened, the last one at the end.
    property var thrown: []
    // Not the one on the paper: that is in front of you.
    readonly property var rows: service.drafts.filter(draft => !service.note || draft.id !== service.note.id)
    readonly property var current: rows[selected] || null

    signal chosen(string id, string template)
    signal closed

    width: 720
    height: content.height + 56
    radius: 14
    color: pt.helpColor
    border.color: pt.helpLineColor
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: rootPlatenDrafts.pt.fadeDuration
        }
    }

    onRowsChanged: selected = Math.max(0, Math.min(selected, rows.length - 1))

    Connections {
        target: rootPlatenDrafts.service

        function onDraftsAnswered(message, isError) {
            rootPlatenDrafts.message = message;
            rootPlatenDrafts.isError = isError;
        }
    }

    function open() {
        selected = 0;
        message = "";
        thrown = [];
        shown = true;
        list.forceActiveFocus();
        service.askDrafts("drafts", "");
    }

    function close() {
        shown = false;
        closed();
    }

    function step(count) {
        selected = Math.max(0, Math.min(rows.length - 1, selected + count));
    }

    function take() {
        const draft = current;

        if (!draft)
            return;
        close();
        chosen(draft.id, draft.template);
    }

    // One at a time: until the answer is here, the chosen row may be another draft.
    function ask(what) {
        if (service.askingDrafts)
            return;
        if (what === "restore") {
            if (thrown.length > 0)
                service.askDrafts(what, thrown[thrown.length - 1]);
            thrown = thrown.slice(0, -1);
        } else if (current) {
            if (what === "discard")
                thrown = thrown.concat([current.id]);
            service.askDrafts(what, current.id);
        }
    }

    function when(iso): string {
        const day = iso.slice(0, 10);
        const now = new Date();
        const yesterday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1);

        if (day === Qt.formatDate(now, "yyyy-MM-dd"))
            return "today " + iso.slice(11, 16);
        if (day === Qt.formatDate(yesterday, "yyyy-MM-dd"))
            return "yesterday " + iso.slice(11, 16);
        return day;
    }

    function linesOf(text): var {
        return text.split("\n").map(line => line.trim()).filter(line => line.length > 0);
    }

    component Small: Text {
        color: rootPlatenDrafts.pt.helpTextColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 14
    }

    Column {
        id: content

        x: 24
        y: 28
        width: parent.width - 48
        spacing: 14

        Text {
            width: parent.width
            text: rootPlatenDrafts.rows.length === 0 ? "No drafts" : rootPlatenDrafts.rows.length + (rootPlatenDrafts.rows.length === 1 ? " draft" : " drafts") + ", not in Logseq"
            color: rootPlatenDrafts.pt.helpKeyColor
            font.family: rootPlatenDrafts.pt.fontFamily
            font.pixelSize: 28
        }
        Rectangle {
            width: parent.width
            height: 1
            color: rootPlatenDrafts.pt.helpLineColor
        }

        ListView {
            id: list

            width: parent.width
            height: Math.min(count * 78, Math.max(78, rootPlatenDrafts.maxHeight - 220))
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: rootPlatenDrafts.visible ? rootPlatenDrafts.rows : []
            currentIndex: rootPlatenDrafts.selected
            highlightMoveDuration: 90
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            Keys.priority: Keys.BeforeItem
            Keys.onPressed: event => {
                const drafts = rootPlatenDrafts;
                const isCtrl = (event.modifiers & Qt.ControlModifier) !== 0;
                const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;

                event.accepted = true;
                if (event.key === Qt.Key_Escape || (event.key === Qt.Key_D && isCtrl))
                    drafts.close();
                else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                    drafts.step(1);
                else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                    drafts.step(-1);
                else if (event.key === Qt.Key_PageDown)
                    drafts.step(8);
                else if (event.key === Qt.Key_PageUp)
                    drafts.step(-8);
                else if (event.isAutoRepeat)
                    // A key held too long must not empty the list.
                    return;
                else if (isEnter && isCtrl)
                    drafts.ask("file");
                else if (isEnter)
                    drafts.take();
                else if (event.key === Qt.Key_Delete)
                    drafts.ask("discard");
                else if (event.key === Qt.Key_Z && isCtrl)
                    drafts.ask("restore");
                else
                    event.accepted = false;
            }

            delegate: Rectangle {
                id: row

                required property var modelData
                required property int index
                readonly property var lines: rootPlatenDrafts.linesOf(modelData.text)

                width: list.width
                height: 74
                radius: 10
                color: index === rootPlatenDrafts.selected ? rootPlatenDrafts.pt.helpLineColor : "transparent"

                Text {
                    x: 14
                    y: 9
                    width: parent.width - when.width - 44
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: row.lines[0] || ""
                    color: rootPlatenDrafts.pt.helpKeyColor
                    font.family: rootPlatenDrafts.pt.fontFamily
                    font.pixelSize: 19
                }
                Small {
                    id: when

                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    y: 13
                    text: rootPlatenDrafts.when(row.modelData.updated)
                }
                Small {
                    id: sheet

                    x: 14
                    y: 43
                    font.family: rootPlatenDrafts.pt.calendarCapsFamily
                    font.pixelSize: 17
                    font.letterSpacing: 1.5
                    text: (row.modelData.page || rootPlatenDrafts.templates.named(row.modelData.template).title || row.modelData.template).toUpperCase()
                }
                Small {
                    x: sheet.x + sheet.width + 14
                    y: 44
                    width: parent.width - x - 14
                    text: (row.modelData.changed ? "changed after it was saved  ·  " : "") + row.lines.slice(1).join("  ")
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (row.index === rootPlatenDrafts.selected)
                            rootPlatenDrafts.take();
                        else
                            rootPlatenDrafts.selected = row.index;
                    }
                }
            }
        }
        Small {
            width: parent.width
            visible: text.length > 0
            wrapMode: Text.Wrap
            color: rootPlatenDrafts.isError ? rootPlatenDrafts.pt.messageErrorColor : rootPlatenDrafts.pt.helpKeyColor
            text: rootPlatenDrafts.message
        }
        Small {
            width: parent.width
            text: rootPlatenDrafts.rows.length === 0 ? "Everything you wrote is in Logseq.  ·  Esc" : "Enter opens  ·  Ctrl+Enter: save to Logseq  ·  Delete: throw away  ·  Ctrl+Z: bring back  ·  Esc"
        }
    }
}
