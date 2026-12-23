import QtQuick

// Finds a book from a rough title. Enter searches, then takes the chosen one: a page you
// have opens, a new one is written first. Shift+Enter makes the page without AI.
Rectangle {
    id: rootPlatenBookFinder

    required property QtObject pt
    required property QtObject books
    property bool shown: false
    property real maxHeight: 900
    // idle | searching | results | writing
    property string phase: "idle"
    property string message: ""
    property bool isError: false
    property string searched: ""
    property var rows: []
    property int selected: 0
    property int seconds: 0
    property string bookStatus: ""
    property string bookMedium: ""
    readonly property var statuses: choices(pt.bookStatus, ["in-progress", "to-read", "finished"])
    readonly property var mediums: choices(pt.bookMedium, ["Kindle", "audio", "ebook", "paper"])
    readonly property bool isTyped: input.text.trim() !== searched

    signal pageReady(string page, string message)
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
            duration: rootPlatenBookFinder.pt.fadeDuration
        }
    }

    function choices(first, others): var {
        return [first].concat(others.filter(other => other !== first));
    }

    function open(query) {
        books.stop();
        input.text = query;
        searched = "";
        rows = [];
        phase = "idle";
        message = "";
        bookStatus = pt.bookStatus;
        bookMedium = pt.bookMedium;
        shown = true;
        input.forceActiveFocus();
        if (query.trim().length > 0)
            search();
    }

    function close() {
        books.stop();
        phase = "idle";
        shown = false;
        closed();
    }

    function search() {
        const query = input.text.trim();

        if (query.length < 2) {
            tell("Type a title first.", false);
            return;
        }
        searched = query;
        rows = [];
        phase = "searching";
        tell("", false);
        books.search(query);
    }

    function take(index, useAi) {
        const row = rows[index];

        if (!row)
            return;
        if (row.page) {
            finish(row.page, "");
            return;
        }
        selected = index;
        phase = "writing";
        tell("", false);
        books.write(row, bookStatus, bookMedium, useAi);
    }

    function finish(page, text) {
        phase = "idle";
        shown = false;
        pageReady(page, text);
    }

    function tell(text, error) {
        message = text;
        isError = error;
    }

    function next(list, value): string {
        return list[(list.indexOf(value) + 1) % list.length];
    }

    function describe(row): string {
        const parts = [];

        if (row.year)
            parts.push(row.year + (row.checked === false ? " (this year is not confirmed)" : ""));
        if (row.series)
            parts.push(row.series + (row.volume ? " " + row.volume : ""));
        if (row.genres && row.genres.length > 0)
            parts.push(row.genres.slice(0, 2).join(", "));
        return parts.join("  ·  ");
    }

    Connections {
        target: rootPlatenBookFinder.books

        function onFound(answer) {
            rootPlatenBookFinder.rows = answer.mine.map(book => ({ title: book.title, authors: [book.author], page: book.page, cover: "" })).concat(answer.matches);
            rootPlatenBookFinder.selected = 0;
            rootPlatenBookFinder.phase = "results";
            if (answer.problem)
                rootPlatenBookFinder.tell(answer.problem, true);
            else if (rootPlatenBookFinder.rows.length === 0)
                rootPlatenBookFinder.tell("No book found. Change the title or add the author, then press Enter.", false);
            else if (answer.corrected)
                rootPlatenBookFinder.tell("Did you mean one of these?", false);
        }

        function onWritten(answer) {
            rootPlatenBookFinder.finish(answer.page, answer.message);
        }

        function onFailed(job, text) {
            if (job !== "search" && job !== "write")
                return;
            rootPlatenBookFinder.phase = rootPlatenBookFinder.rows.length > 0 ? "results" : "idle";
            if (job === "search")
                rootPlatenBookFinder.searched = "";
            rootPlatenBookFinder.tell(text + (job === "write" ? " Enter tries again, Shift+Enter makes the page without AI." : " Enter tries again."), true);
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: rootPlatenBookFinder.phase === "writing" || rootPlatenBookFinder.phase === "searching"
        onRunningChanged: rootPlatenBookFinder.seconds = 0
        onTriggered: rootPlatenBookFinder.seconds++
    }

    component Small: Text {
        color: rootPlatenBookFinder.pt.helpTextColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 15
    }

    Column {
        id: content

        x: 28
        y: 28
        width: parent.width - 56
        spacing: 14

        ListView {
            id: list

            width: parent.width
            height: Math.min(contentHeight, Math.max(124, rootPlatenBookFinder.maxHeight - 220))
            visible: count > 0
            clip: true
            model: rootPlatenBookFinder.rows
            currentIndex: rootPlatenBookFinder.selected
            highlightMoveDuration: 80

            delegate: Rectangle {
                id: row

                required property var modelData
                required property int index
                readonly property bool isSelected: index === rootPlatenBookFinder.selected

                width: ListView.view.width
                height: 124
                radius: 8
                color: isSelected ? rootPlatenBookFinder.pt.helpLineColor : "transparent"
                opacity: rootPlatenBookFinder.phase === "writing" && !isSelected ? 0.35 : 1

                Rectangle {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 68
                    height: 102
                    color: rootPlatenBookFinder.pt.printSpotColor

                    Text {
                        anchors.centerIn: parent
                        text: row.modelData.title.charAt(0).toUpperCase()
                        color: rootPlatenBookFinder.pt.helpKeyColor
                        font.family: rootPlatenBookFinder.pt.calendarCapsFamily
                        font.pixelSize: 44
                    }
                    Image {
                        anchors.fill: parent
                        source: String(row.modelData.cover || "").replace(/-L\.jpg$/, "-M.jpg")
                        asynchronous: true
                        mipmap: true
                        fillMode: Image.PreserveAspectCrop
                    }
                }
                Column {
                    x: 98
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 16
                    spacing: 5

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: row.modelData.title.toUpperCase()
                        color: rootPlatenBookFinder.pt.helpKeyColor
                        font.family: rootPlatenBookFinder.pt.calendarCapsFamily
                        font.pixelSize: 28
                        font.letterSpacing: 2
                    }
                    Small {
                        width: parent.width
                        font.pixelSize: 17
                        text: row.modelData.authors.join(", ")
                    }
                    Small {
                        width: parent.width
                        visible: text.length > 0
                        text: rootPlatenBookFinder.describe(row.modelData)
                    }
                    Small {
                        width: parent.width
                        visible: !!row.modelData.page
                        color: rootPlatenBookFinder.pt.helpKeyColor
                        text: "You have this page. Enter opens it."
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: rootPlatenBookFinder.phase === "results"
                    onClicked: rootPlatenBookFinder.take(row.index, true)
                }
            }
        }

        Small {
            width: parent.width
            visible: text.length > 0
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            color: rootPlatenBookFinder.isError ? rootPlatenBookFinder.pt.messageErrorColor : rootPlatenBookFinder.pt.helpKeyColor
            text: {
                const time = rootPlatenBookFinder.seconds > 1 ? "  " + rootPlatenBookFinder.seconds + " s" : "";

                if (rootPlatenBookFinder.phase === "searching")
                    return "Looking for it…" + time;
                if (rootPlatenBookFinder.phase === "writing")
                    return "Preparing the page, without spoilers…" + time + "   Esc stops.";
                return rootPlatenBookFinder.message;
            }
        }
        Small {
            width: parent.width
            text: "New page:  " + rootPlatenBookFinder.bookStatus + " (Shift+Tab)  ·  " + rootPlatenBookFinder.bookMedium + " (Tab)  ·  text by " + rootPlatenBookFinder.pt.bookAi + " (Shift+Enter: none)"
        }
        Rectangle {
            width: parent.width
            height: 1
            color: rootPlatenBookFinder.pt.helpLineColor
        }
        // Last, so it stays where it is while the results above it change.
        TextInput {
            id: input

            width: parent.width
            readOnly: rootPlatenBookFinder.phase === "writing"
            color: rootPlatenBookFinder.pt.helpKeyColor
            selectionColor: rootPlatenBookFinder.pt.selectionColor
            font.family: rootPlatenBookFinder.pt.fontFamily
            font.pixelSize: 28
            clip: true

            Keys.onPressed: event => {
                const finder = rootPlatenBookFinder;

                event.accepted = true;
                if (event.key === Qt.Key_Escape) {
                    if (finder.phase === "writing") {
                        finder.books.stop();
                        finder.phase = "results";
                        finder.tell("Stopped. No page was made.", false);
                    } else {
                        finder.close();
                    }
                } else if (finder.phase === "writing") {
                    return;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (finder.phase !== "results" || finder.isTyped || finder.rows.length === 0)
                        finder.search();
                    else
                        finder.take(finder.selected, !(event.modifiers & Qt.ShiftModifier));
                } else if (event.key === Qt.Key_Down) {
                    finder.selected = Math.min(finder.selected + 1, Math.max(0, finder.rows.length - 1));
                } else if (event.key === Qt.Key_Up) {
                    finder.selected = Math.max(0, finder.selected - 1);
                } else if (event.key === Qt.Key_Tab) {
                    finder.bookMedium = finder.next(finder.mediums, finder.bookMedium);
                } else if (event.key === Qt.Key_Backtab) {
                    finder.bookStatus = finder.next(finder.statuses, finder.bookStatus);
                } else {
                    event.accepted = false;
                }
            }

            Text {
                visible: input.text.length === 0
                text: "Which book?"
                color: rootPlatenBookFinder.pt.helpTextColor
                opacity: 0.55
                font: input.font
            }
        }
    }
}
