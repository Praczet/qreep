import QtQuick
import "../../components" as Components

// The Carnet: first how much you have played (HabloCarnetActivity), then every
// word in the pack, how far it has climbed and how it has gone, read from the
// same log as the ladder. Read-only; Ctrl+Delete still throws the selected card away.
FocusScope {
    id: rootHabloCarnetPanel

    required property QtObject theme
    required property QtObject service
    property string interfaceLanguage: "fr"
    property bool peeking: false

    signal closeRequested

    readonly property QtObject st: theme.modules.hablo
    // activity | words | summary. Opens on activity every time.
    readonly property var views: ["activity", "words", "summary"]
    readonly property var viewLabels: views.map(id => t("carnet" + id.charAt(0).toUpperCase() + id.slice(1)))
    property string view: "activity"
    readonly property bool wordsShown: view === "words"
    readonly property var filters: ["all", "due", "hard", "done", "new"]
    readonly property var filterLabels: filters.map(id => t("filter" + id.charAt(0).toUpperCase() + id.slice(1)))
    property string filter: "all"
    // Typed straight into the panel, like everywhere else in Qreep.
    property string query: ""
    readonly property var rows: buildRows(service.cards, service.wordStats, service.rungs, service.meaningRungs, service.reviews, filter, query)
    readonly property var row: rows.length > 0 ? rows[Math.min(list.currentIndex, rows.length - 1)] : null
    // What the window's speed bar and the bad card key act on.
    readonly property var card: wordsShown && row ? row.card : null
    readonly property bool speechLocked: false

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    // Arguments only so the binding above notices when any of them changes.
    function buildRows(cards, stats, rungs, meaningRungs, reviews, which, text) {
        const now = Date.now();
        const needle = service.clean(text);

        return cards.map(item => {
            const key = service.clean(item.word);
            const wordStats = service.statsOf(item.word);
            const review = reviews[key];

            return {
                card: item,
                stats: wordStats,
                rung: rungs[key] || 0,
                meaning: meaningRungs[key] || 0,
                due: review ? service.nextDue(item.word) <= now : false,
                // Mostly wrong after a couple of tries, or "totally not yet" last time.
                hard: (wordStats.attempts >= 2 && wordStats.exact / wordStats.attempts < st.carnetHardRatio) || (review && review.last === "never")
            };
        }).filter(item => {
            if (needle.length > 0 && service.clean(item.card.word).indexOf(needle) < 0)
                return false;
            if (which === "due")
                return item.due;
            if (which === "hard")
                return item.hard;
            if (which === "done")
                return item.rung >= service.rungTasks.length;
            if (which === "new")
                return item.stats.attempts === 0;
            return true;
        }).sort((left, right) => left.card.word.localeCompare(right.card.word, service.pack ? service.pack.language : "fr"));
    }

    function dueLabel(word) {
        const review = service.reviews[service.clean(word)];

        if (!review)
            return t("dueNever");

        const days = Math.ceil((service.nextDue(word) - Date.now()) / 86400000);

        return days <= 0 ? t("dueNow") : t("dueIn").replace("%1", days);
    }

    // "puzzle:easy" -> "Puzzle · Facile"; flashcards are the Révision tab.
    function taskLabel(task) {
        const parts = task.split(":");
        const base = parts[0] === "flashcard" ? "cards" : parts[0];

        return t(base) + (parts.length > 1 ? " · " + t(parts[1]) : "");
    }

    function verdictMark(verdict) {
        if (verdict === "exact" || verdict === "known")
            return { text: "✓", color: st.correctColor };
        if (verdict === "lost" || verdict === "wrong" || verdict === "never")
            return { text: "✗", color: st.wrongColor };
        return { text: "~", color: st.nearColor };
    }

    // Only where typing is the answer: hangman's typed is every guess, and the
    // puzzle's is the pieces in order. Definition's is the wrong word picked.
    function typedShown(entry) {
        const base = entry.task.split(":")[0];

        return entry.verdict !== "exact" && entry.typed.length > 0 && (base === "cover" || base === "definition");
    }

    function shortDate(at) {
        return Qt.formatDate(new Date(at), "dd.MM.");
    }

    function stepFilter(step) {
        const index = (filters.indexOf(filter) + step + filters.length) % filters.length;

        filter = filters[index];
        list.currentIndex = 0;
    }

    onQueryChanged: list.currentIndex = 0

    component Dots: Row {
        id: dots

        required property int count
        required property int filled

        spacing: rootHabloCarnetPanel.st.carnetDotSpacing

        Repeater {
            model: dots.count

            Rectangle {
                required property int index

                anchors.verticalCenter: parent.verticalCenter
                width: rootHabloCarnetPanel.st.rungDotSize
                height: rootHabloCarnetPanel.st.rungDotSize
                radius: width / 2
                color: index < dots.filled ? rootHabloCarnetPanel.st.accentColor : "transparent"
                border.width: 1
                // Lighter than the ladder's outline: it has to show on the selected row too.
                border.color: index < dots.filled ? rootHabloCarnetPanel.st.accentColor : rootHabloCarnetPanel.st.secondaryTextColor
            }
        }
    }

    component Fact: Item {
        id: fact

        required property string label
        default property alias content: value.data

        width: parent ? parent.width : 0
        height: labelText.implicitHeight

        Text {
            id: labelText

            width: rootHabloCarnetPanel.st.carnetFactLabelWidth
            text: fact.label
            color: rootHabloCarnetPanel.st.secondaryTextColor
            font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
        }

        // One line each, so centring on the label keeps dots and text level.
        Item {
            id: value

            anchors.left: labelText.right
            anchors.right: parent.right
            anchors.verticalCenter: labelText.verticalCenter
            height: childrenRect.height
        }
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const viewIndex = event.key - Qt.Key_1;

            if (viewIndex >= 0 && viewIndex < rootHabloCarnetPanel.views.length && !(event.modifiers & Qt.ControlModifier)) {
                rootHabloCarnetPanel.view = rootHabloCarnetPanel.views[viewIndex];
                event.accepted = true;
                return;
            }

            if (!rootHabloCarnetPanel.wordsShown) {
                if (event.key === Qt.Key_Escape) {
                    rootHabloCarnetPanel.closeRequested();
                    event.accepted = true;
                }
                return;
            }

            if (event.key === Qt.Key_Escape) {
                if (rootHabloCarnetPanel.query.length > 0)
                    rootHabloCarnetPanel.query = "";
                else
                    rootHabloCarnetPanel.closeRequested();
            } else if (event.key === Qt.Key_Tab) {
                if (!event.isAutoRepeat)
                    rootHabloCarnetPanel.peeking = true;
            } else if (event.key === Qt.Key_Down) {
                list.incrementCurrentIndex();
            } else if (event.key === Qt.Key_Up) {
                list.decrementCurrentIndex();
            } else if (event.key === Qt.Key_PageDown) {
                list.currentIndex = Math.min(list.count - 1, list.currentIndex + rootHabloCarnetPanel.st.carnetPageStep);
            } else if (event.key === Qt.Key_PageUp) {
                list.currentIndex = Math.max(0, list.currentIndex - rootHabloCarnetPanel.st.carnetPageStep);
            } else if (event.key === Qt.Key_Home) {
                list.currentIndex = 0;
            } else if (event.key === Qt.Key_End) {
                list.currentIndex = Math.max(0, list.count - 1);
            } else if (event.key === Qt.Key_Right) {
                rootHabloCarnetPanel.stepFilter(1);
            } else if (event.key === Qt.Key_Left) {
                rootHabloCarnetPanel.stepFilter(-1);
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (rootHabloCarnetPanel.card)
                    rootHabloCarnetPanel.service.audio.say(rootHabloCarnetPanel.card.word);
            } else if (event.key === Qt.Key_Backspace) {
                rootHabloCarnetPanel.query = rootHabloCarnetPanel.query.slice(0, -1);
            } else if (event.text.length === 1 && /[^\s\d]/.test(event.text) && !(event.modifiers & Qt.ControlModifier)) {
                rootHabloCarnetPanel.query += event.text;
            } else {
                return;
            }
            event.accepted = true;
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Tab && !event.isAutoRepeat) {
                rootHabloCarnetPanel.peeking = false;
                event.accepted = true;
            }
        }
    }

    Item {
        id: header

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            leftMargin: rootHabloCarnetPanel.st.panelPadding
            rightMargin: rootHabloCarnetPanel.st.panelPadding
            topMargin: rootHabloCarnetPanel.st.sectionSpacing
        }
        height: rootHabloCarnetPanel.st.languageButtonHeight

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: rootHabloCarnetPanel.service.languageName + " · " + rootHabloCarnetPanel.t("carnet")
            color: rootHabloCarnetPanel.st.secondaryTextColor
            font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
            font.bold: true
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: rootHabloCarnetPanel.st.sectionSpacing

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: rootHabloCarnetPanel.rows.length + " / " + rootHabloCarnetPanel.service.cards.length + " " + rootHabloCarnetPanel.t("words")
                color: rootHabloCarnetPanel.st.secondaryTextColor
                font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
            }
        }
    }

    Item {
        id: filterBar

        anchors {
            left: parent.left
            right: parent.right
            top: header.bottom
            leftMargin: rootHabloCarnetPanel.st.panelPadding
            rightMargin: rootHabloCarnetPanel.st.panelPadding
            topMargin: rootHabloCarnetPanel.st.sectionSpacing
        }
        height: filterChoice.implicitHeight

        Components.QySegmented {
            id: viewChoice

            anchors.left: parent.left
            tokens: rootHabloCarnetPanel.theme.modules.qyui
            options: rootHabloCarnetPanel.viewLabels
            current: rootHabloCarnetPanel.viewLabels[rootHabloCarnetPanel.views.indexOf(rootHabloCarnetPanel.view)]
            onPicked: option => rootHabloCarnetPanel.view = rootHabloCarnetPanel.views[rootHabloCarnetPanel.viewLabels.indexOf(option)]
        }

        Components.QySegmented {
            id: filterChoice

            visible: rootHabloCarnetPanel.wordsShown
            anchors.left: viewChoice.right
            anchors.leftMargin: rootHabloCarnetPanel.st.sectionSpacing
            tokens: rootHabloCarnetPanel.theme.modules.qyui
            options: rootHabloCarnetPanel.filterLabels
            current: rootHabloCarnetPanel.filterLabels[rootHabloCarnetPanel.filters.indexOf(rootHabloCarnetPanel.filter)]
            onPicked: option => {
                rootHabloCarnetPanel.filter = rootHabloCarnetPanel.filters[rootHabloCarnetPanel.filterLabels.indexOf(option)];
                list.currentIndex = 0;
            }
        }

        Text {
            visible: rootHabloCarnetPanel.wordsShown
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: rootHabloCarnetPanel.query.length > 0 ? "⌕ " + rootHabloCarnetPanel.query : rootHabloCarnetPanel.t("carnetTypeToFilter")
            color: rootHabloCarnetPanel.query.length > 0 ? rootHabloCarnetPanel.st.accentColor : rootHabloCarnetPanel.st.secondaryTextColor
            font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
        }
    }

    HabloCarnetActivity {
        visible: rootHabloCarnetPanel.view === "activity"
        anchors {
            left: parent.left
            right: parent.right
            top: filterBar.bottom
            bottom: hint.top
            leftMargin: rootHabloCarnetPanel.st.panelPadding
            rightMargin: rootHabloCarnetPanel.st.panelPadding
            topMargin: rootHabloCarnetPanel.st.sectionSpacing
            bottomMargin: rootHabloCarnetPanel.st.sectionSpacing
        }
        st: rootHabloCarnetPanel.st
        service: rootHabloCarnetPanel.service
        interfaceLanguage: rootHabloCarnetPanel.interfaceLanguage
    }

    HabloCarnetSummary {
        visible: rootHabloCarnetPanel.view === "summary"
        anchors {
            left: parent.left
            right: parent.right
            top: filterBar.bottom
            bottom: hint.top
            leftMargin: rootHabloCarnetPanel.st.panelPadding
            rightMargin: rootHabloCarnetPanel.st.panelPadding
            topMargin: rootHabloCarnetPanel.st.sectionSpacing
            bottomMargin: rootHabloCarnetPanel.st.sectionSpacing
        }
        st: rootHabloCarnetPanel.st
        service: rootHabloCarnetPanel.service
        interfaceLanguage: rootHabloCarnetPanel.interfaceLanguage
    }

    ListView {
        id: list

        visible: rootHabloCarnetPanel.wordsShown
        anchors {
            left: parent.left
            top: filterBar.bottom
            bottom: hint.top
            leftMargin: rootHabloCarnetPanel.st.panelPadding
            topMargin: rootHabloCarnetPanel.st.sectionSpacing
            bottomMargin: rootHabloCarnetPanel.st.sectionSpacing
        }
        width: Math.round((parent.width - rootHabloCarnetPanel.st.panelPadding * 2) * rootHabloCarnetPanel.st.carnetListShare)
        clip: true
        model: rootHabloCarnetPanel.rows
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0

        Text {
            visible: list.count === 0
            anchors.centerIn: parent
            width: parent.width
            text: rootHabloCarnetPanel.t("carnetEmpty")
            color: rootHabloCarnetPanel.st.secondaryTextColor
            font.pixelSize: rootHabloCarnetPanel.st.bodyPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        delegate: Rectangle {
            id: wordRow

            required property var modelData
            required property int index
            readonly property bool current: ListView.isCurrentItem

            width: ListView.view.width
            height: rootHabloCarnetPanel.st.carnetRowHeight
            radius: rootHabloCarnetPanel.st.controlRadius
            color: current ? rootHabloCarnetPanel.st.levelActiveColor : rowHover.hovered ? rootHabloCarnetPanel.st.hoverColor : "transparent"
            border.width: current ? 1 : 0
            border.color: rootHabloCarnetPanel.st.accentColor

            HoverHandler {
                id: rowHover

                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: list.currentIndex = wordRow.index
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: rootHabloCarnetPanel.st.carnetRowPadding
                anchors.right: rowFacts.left
                anchors.verticalCenter: parent.verticalCenter
                text: wordRow.modelData.card.word
                color: wordRow.modelData.hard ? rootHabloCarnetPanel.st.wrongColor : rootHabloCarnetPanel.st.primaryTextColor
                font.pixelSize: rootHabloCarnetPanel.st.carnetRowPixelSize
                elide: Text.ElideRight
            }

            Row {
                id: rowFacts

                anchors.right: parent.right
                anchors.rightMargin: rootHabloCarnetPanel.st.carnetRowPadding
                anchors.verticalCenter: parent.verticalCenter
                spacing: rootHabloCarnetPanel.st.sectionSpacing

                Dots {
                    anchors.verticalCenter: parent.verticalCenter
                    count: rootHabloCarnetPanel.service.rungTasks.length
                    filled: wordRow.modelData.rung
                }

                Dots {
                    anchors.verticalCenter: parent.verticalCenter
                    count: rootHabloCarnetPanel.service.meaningTasks.length
                    filled: wordRow.modelData.meaning
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootHabloCarnetPanel.st.carnetScoreWidth
                    text: wordRow.modelData.stats.attempts > 0 ? wordRow.modelData.stats.exact + "/" + wordRow.modelData.stats.attempts : "—"
                    color: rootHabloCarnetPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                    horizontalAlignment: Text.AlignRight
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootHabloCarnetPanel.st.carnetDueWidth
                    text: rootHabloCarnetPanel.dueLabel(wordRow.modelData.card.word)
                    color: wordRow.modelData.due ? rootHabloCarnetPanel.st.nearColor : rootHabloCarnetPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }

    // The selected word, front and back, with its record.
    Item {
        id: detail

        readonly property var row: rootHabloCarnetPanel.row
        readonly property var card: row ? row.card : null

        anchors {
            left: list.right
            right: parent.right
            top: list.top
            bottom: list.bottom
            leftMargin: rootHabloCarnetPanel.st.panelPadding
            rightMargin: rootHabloCarnetPanel.st.panelPadding
        }
        clip: true
        visible: rootHabloCarnetPanel.wordsShown && !!card

        Column {
            width: parent.width
            spacing: rootHabloCarnetPanel.st.carnetDetailSpacing

            HabloCard {
                width: parent.width
                st: rootHabloCarnetPanel.st

                Text {
                    width: parent.width
                    text: detail.card ? detail.card.word : ""
                    color: rootHabloCarnetPanel.st.primaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.carnetWordPixelSize
                    font.letterSpacing: rootHabloCarnetPanel.st.wordLetterSpacing
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: detail.card ? (rootHabloCarnetPanel.peeking ? detail.card.english : [detail.card.pronunciation || "", detail.card.pos].filter(part => part.length > 0).join(" · ")) : ""
                    color: rootHabloCarnetPanel.st.accentColor
                    font.pixelSize: rootHabloCarnetPanel.st.metaPixelSize
                    wrapMode: Text.WordWrap
                }

                Text {
                    width: parent.width
                    text: detail.card ? (rootHabloCarnetPanel.peeking ? detail.card.englishDefinition : detail.card.definition) : ""
                    color: rootHabloCarnetPanel.st.primaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.carnetBodyPixelSize
                    wrapMode: Text.WordWrap
                }

                Text {
                    width: parent.width
                    text: detail.card ? (rootHabloCarnetPanel.peeking ? detail.card.sentenceEnglish : detail.card.sentence) : ""
                    color: rootHabloCarnetPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.carnetBodyPixelSize
                    font.italic: true
                    wrapMode: Text.WordWrap
                }
            }

            Item {
                width: parent.width
                height: rootHabloCarnetPanel.st.carnetDetailSpacing
            }

            Fact {
                label: rootHabloCarnetPanel.t("spelling")

                Row {
                    spacing: rootHabloCarnetPanel.st.accentKeySpacing * 2

                    Dots {
                        anchors.verticalCenter: parent.verticalCenter
                        count: rootHabloCarnetPanel.service.rungTasks.length
                        filled: detail.row ? detail.row.rung : 0
                    }

                    Text {
                        text: !detail.row ? "" : detail.row.rung >= rootHabloCarnetPanel.service.rungTasks.length ? rootHabloCarnetPanel.t("carnetDone") : rootHabloCarnetPanel.taskLabel(rootHabloCarnetPanel.service.rungTasks[detail.row.rung])
                        color: rootHabloCarnetPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                    }
                }
            }

            Fact {
                label: rootHabloCarnetPanel.t("meaning")

                Dots {
                    count: rootHabloCarnetPanel.service.meaningTasks.length
                    filled: detail.row ? detail.row.meaning : 0
                }
            }

            Fact {
                label: rootHabloCarnetPanel.t("cards")

                Text {
                    text: detail.card ? rootHabloCarnetPanel.dueLabel(detail.card.word) : ""
                    color: detail.row && detail.row.due ? rootHabloCarnetPanel.st.nearColor : rootHabloCarnetPanel.st.primaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                }
            }

            Fact {
                label: rootHabloCarnetPanel.t("attempts")

                Text {
                    text: detail.row && detail.row.stats.attempts > 0 ? rootHabloCarnetPanel.t("exactOf").replace("%1", detail.row.stats.exact).replace("%2", detail.row.stats.attempts) : "—"
                    color: rootHabloCarnetPanel.st.primaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                }
            }

            Fact {
                label: rootHabloCarnetPanel.t("trouble")

                Text {
                    readonly property var spots: detail.card ? rootHabloCarnetPanel.service.troubleOf(detail.card.word, rootHabloCarnetPanel.st.carnetTroubleCount) : []

                    text: spots.length > 0 ? spots.join("  ·  ") : "—"
                    color: spots.length > 0 ? rootHabloCarnetPanel.st.wrongColor : rootHabloCarnetPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                }
            }

            // The day q-hablo-inbox accepted the card. Hand-written pack cards have none.
            Fact {
                label: rootHabloCarnetPanel.t("added")

                Text {
                    text: !detail.card ? "" : detail.card.added ? Qt.formatDate(new Date(detail.card.added), "dd.MM.yyyy") : rootHabloCarnetPanel.t("addedBuiltIn")
                    color: detail.card && detail.card.added ? rootHabloCarnetPanel.st.primaryTextColor : rootHabloCarnetPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                }
            }

            Item {
                width: parent.width
                height: rootHabloCarnetPanel.st.carnetDetailSpacing
            }

            Text {
                text: rootHabloCarnetPanel.t("history")
                color: rootHabloCarnetPanel.st.secondaryTextColor
                font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                font.bold: true
            }

            Text {
                visible: !detail.row || detail.row.stats.history.length === 0
                text: rootHabloCarnetPanel.t("historyNone")
                color: rootHabloCarnetPanel.st.secondaryTextColor
                font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
            }

            Repeater {
                model: detail.row ? detail.row.stats.history : []

                Row {
                    id: historyRow

                    required property var modelData
                    readonly property var mark: rootHabloCarnetPanel.verdictMark(modelData.verdict)

                    spacing: rootHabloCarnetPanel.st.accentKeySpacing * 2

                    Text {
                        width: rootHabloCarnetPanel.st.carnetMarkWidth
                        text: historyRow.mark.text
                        color: historyRow.mark.color
                        font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                    }

                    Text {
                        width: rootHabloCarnetPanel.st.carnetDateWidth
                        text: rootHabloCarnetPanel.shortDate(historyRow.modelData.at)
                        color: rootHabloCarnetPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                    }

                    Text {
                        width: detail.width - rootHabloCarnetPanel.st.carnetMarkWidth - rootHabloCarnetPanel.st.carnetDateWidth - rootHabloCarnetPanel.st.accentKeySpacing * 4
                        elide: Text.ElideRight
                        text: rootHabloCarnetPanel.taskLabel(historyRow.modelData.task) + (rootHabloCarnetPanel.typedShown(historyRow.modelData) ? "  ·  " + historyRow.modelData.typed : "")
                        color: rootHabloCarnetPanel.st.primaryTextColor
                        font.pixelSize: rootHabloCarnetPanel.st.headerPixelSize
                    }
                }
            }
        }
    }

    Text {
        id: hint

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: rootHabloCarnetPanel.st.panelPadding
            rightMargin: rootHabloCarnetPanel.st.panelPadding
            // Clear of the window's "card thrown away" note just below.
            bottomMargin: rootHabloCarnetPanel.st.sectionSpacing * 2
        }
        text: rootHabloCarnetPanel.t(({
                activity: "hintCarnetActivity",
                words: "hintCarnet",
                summary: "hintCarnetSummary"
            })[rootHabloCarnetPanel.view])
        color: rootHabloCarnetPanel.st.secondaryTextColor
        font.pixelSize: rootHabloCarnetPanel.st.hintPixelSize
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
    }
}
