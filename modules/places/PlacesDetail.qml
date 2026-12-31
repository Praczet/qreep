import QtQuick

// Right side: the selected project (where it stands, what opens it, its files) or a
// place's blocks. Owns the keyboard focus inside the page.
Flickable {
    id: rootPlacesDetail

    required property QtObject theme
    required property QtObject service

    readonly property QtObject pt: theme.modules.places
    readonly property var project: service.selected
    readonly property var summary: service.selectedSummary
    readonly property var detail: service.detail
    readonly property var stats: project ? (service.languages[project.id] || null) : null
    readonly property QtObject numbers: PlacesNumbers {}
    property QtObject questLogController: null
    // Shortcuts show while their modifier is held.
    property bool ctrlHeld: false
    property bool altHeld: false
    readonly property int halfWidth: (width - pt.columnGap) / 2
    // As many rows as the page has room for below the tabs.
    readonly property int listRows: Math.max(pt.minListRows, Math.min(pt.maxListRows, Math.floor((height - files.y - pt.tabHeight - 10 - (factsLine.visible ? factsLine.height + column.spacing : 0)) / pt.pageRowHeight)))
    // Editor first so a plain Enter still opens the editor.
    readonly property var actions: buildActions()
    property int actionIndex: 0

    readonly property bool isPlace: project !== null && project.kind === "place"
    // Blocks on screen: "hideWhenEmpty" ones step aside while they have
    // nothing (usb with no drive). Apps come first, as a row under the numbers.
    // Alt numbers follow what is visible, in reading order.
    readonly property var blocks: {
        const shown = project ? project.blocks.filter(block => !(block.hideWhenEmpty && service.blockItems(block).length === 0)) : [];
        return shown.filter(block => block.type === "apps").concat(shown.filter(block => block.type !== "apps"));
    }

    // Masonry in segments: a "wide" block takes the full width and starts a
    // new segment; between wide ones, each block goes to the shorter of two
    // columns. Heights are estimated from contents (rows x row height), not
    // measured, which would loop back into the layout.
    readonly property var blockSegments: {
        const segments = [];
        let current = null;

        for (const block of blocks) {
            if (block.wide || block.type === "apps") {
                current = null;
                segments.push({
                    wide: block
                });
                continue;
            }
            if (!current) {
                current = {
                    left: [],
                    right: [],
                    leftHeight: 0,
                    rightHeight: 0
                };
                segments.push(current);
            }

            const height = estimateBlockHeight(block);

            if (current.leftHeight <= current.rightHeight) {
                current.left.push(block);
                current.leftHeight += height;
            } else {
                current.right.push(block);
                current.rightHeight += height;
            }
        }
        return segments;
    }

    function estimateBlockHeight(block) {
        const items = service.blockItems(block);
        const chrome = 44 + pt.pageGap;

        if (block.type === "calendar")
            return chrome + items.length * pt.pageRowHeight + items.filter((item, index) => index === 0 || items[index - 1].day !== item.day).length * 26;
        // A folder's contents stand in two columns.
        return chrome + (block.type === "folder" ? Math.ceil(items.length / 2) + 1 : Math.max(1, items.length)) * pt.pageRowHeight;
    }

    // Something in a card was picked (click, or Enter while selected). item is
    // { kind: "file" | "folder" | "app", path | id }; the panel decides what
    // happens: Open with for files and folders, launch for apps.
    signal itemChosen(var item)

    // The one file list of a project page. The order is the Alt+N order.
    readonly property var fileTabs: [
        { id: "uncommitted", label: detail.changes.length > 0 ? "Changed " + detail.changes.length : "Changed" },
        { id: "pinned", label: "Pinned" },
        { id: "recent", label: "Recent" },
        { id: "docs", label: "Docs" },
        { id: "commits", label: "Commits" }
    ]
    property string fileTab: "recent"
    // The chosen tab, or the first one that has something.
    readonly property string shownTab: [fileTab, "recent", "uncommitted", "pinned", "docs", "commits"].find(tab => fileRows(tab).length > 0) ?? "recent"

    // Keyboard focus inside cards. A project has its file tabs first, then its
    // blocks; a place has only blocks. Alt+N is the Nth card in this
    // order; "" means the project list has the arrows.
    readonly property var cardOrder: project ? (isPlace ? [] : fileTabs.map(tab => tab.id)).concat(blocks.map(block => block.id)) : []
    property string focusedCard: ""
    property int focusedIndex: 0
    readonly property var focusedItems: cardItems(focusedCard)

    // --- where you were -----------------------------------------------------
    // The spot to go back to: { card, key, index, tab, action }. It stays for a few
    // seconds, because the lists are read again after opening and a file you just
    // edited moves up. Whatever you do yourself ends it.
    property var returnTo: null
    property bool returning: false
    readonly property var returnItems: returnTo ? cardItems(returnTo.card) : []

    onReturnItemsChanged: settle()
    onFocusedIndexChanged: endReturn()
    onActionIndexChanged: endReturn()

    Timer {
        id: returnTimer

        interval: 5000
        onTriggered: rootPlacesDetail.returnTo = null
    }

    function endReturn() {
        if (!returning)
            returnTo = null;
    }

    // What an item is, whatever its place in the list. Empty for calendar events: what
    // they are called stays out of the state file, so those go by position.
    function itemKey(item) {
        if (!item || item.kind === "event")
            return "";
        return [item.kind, item.path, item.absolutePath, item.line, item.hash, item.id, item.host, item.key, item.device].filter(part => part !== undefined && part !== "").join("|");
    }

    function whereYouAre() {
        return { card: focusedCard, key: itemKey(focusedItem()), index: focusedIndex, tab: fileTab, action: actionIndex };
    }

    function goBack(spot) {
        returning = true;
        actionIndex = Math.max(0, Math.min(actions.length - 1, spot.action || 0));
        if (fileTabs.some(tab => tab.id === spot.tab))
            fileTab = spot.tab;
        returning = false;
        returnTo = spot.card ? spot : null;
        returnTimer.restart();
    }

    function settle() {
        if (!returnTo || returnItems.length === 0)
            return;
        const at = returnTo.key ? returnItems.findIndex(item => itemKey(item) === returnTo.key) : -1;

        returning = true;
        focusedCard = returnTo.card;
        focusedIndex = at >= 0 ? at : Math.max(0, Math.min(returnItems.length - 1, returnTo.index || 0));
        returning = false;
    }

    // A click: you are at that item from now on, like after the arrows.
    function choose(item) {
        const key = itemKey(item);
        const at = card => cardItems(card).findIndex(candidate => itemKey(candidate) === key);
        const card = key ? [shownTab].concat(cardOrder).find(candidate => cardOrder.includes(candidate) && at(candidate) >= 0) : undefined;

        if (card) {
            focusedCard = card;
            focusedIndex = at(card);
        }
        itemChosen(item);
    }

    onFocusedCardChanged: {
        endReturn();
        if (fileTabs.some(tab => tab.id === focusedCard))
            fileTab = focusedCard;
    }

    function focusCard(card) {
        focusedCard = card;
        focusedIndex = 0;
    }

    // Rows of a tab: { name, folder, note, tone, item }.
    function fileRows(tab) {
        const file = (path, note, tone) => Object.assign(numbers.splitPath(path), { note: note, tone: tone, item: { kind: "file", path: path } });

        switch (tab) {
        case "uncommitted":
            // A rename reads "old -> new"; the new one is the file that exists.
            return detail.changes.map(change => file(change.path.replace(/^.* -> /, ""), changeWord(change.status), changeColor(change.status)));
        case "pinned":
            return service.pinnedFiles().map(path => file(path, "", pt.primaryTextColor));
        case "recent":
            return detail.recent.map(entry => file(entry.path, service.ago(entry.time), pt.primaryTextColor));
        case "docs":
            return detail.docs.map(entry => file(entry.path, service.ago(entry.time), pt.primaryTextColor));
        case "commits":
            return detail.commits.map(commit => ({ name: commit.subject, folder: commit.hash, note: service.ago(commit.time), tone: pt.primaryTextColor, item: { kind: "commit", hash: commit.hash, text: commit.subject } }));
        }
        return [];
    }

    function cardItems(card) {
        if (card === "quest")
            return top.activeQuest ? [{ kind: "quest", project: project.id, quest: top.activeQuest.id }] : [];
        if (fileTabs.some(tab => tab.id === card))
            return fileRows(card).slice(0, listRows).map(row => row.item);

        const block = blocks.find(candidate => candidate.id === card);
        if (!block)
            return [];
        // The "and 14 more" line under a folder is a stop too: the folder itself.
        return service.blockItems(block).concat(folderRest(block) > 0 ? [{ kind: "folder", path: block.path }] : []);
    }

    // How many of a folder's entries did not fit under its "limit".
    function folderRest(block) {
        return block.type === "folder" ? Math.max(0, service.folderTotal(block) - service.blockItems(block).length) : 0;
    }

    // "Alt+3" for the third card, nothing past 9.
    function shortcutFor(card) {
        const number = cardOrder.indexOf(card) + 1;
        return number > 0 && number <= 9 ? "Alt+" + number : "";
    }

    // Alt+number: 1-based position in cardOrder. Empty cards are skipped silently.
    function focusCardNumber(number) {
        const card = cardOrder[number - 1];

        if (card && cardItems(card).length > 0) {
            focusedCard = card;
            focusedIndex = 0;
        }
    }

    // Alt+F: into the file tab on show; from inside the tabs, the next one with something.
    function focusFiles() {
        const tabs = isPlace ? [] : fileTabs.map(tab => tab.id).filter(tab => fileRows(tab).length > 0);

        if (tabs.length === 0)
            return;
        const at = tabs.indexOf(focusedCard);
        focusCard(at < 0 ? shownTab : tabs[(at + 1) % tabs.length]);
    }

    // Left/Right: the next card in cardOrder that has items, wrapping.
    function stepCard(step) {
        if (cardOrder.length === 0)
            return;

        const start = Math.max(0, cardOrder.indexOf(focusedCard));

        for (let offset = 1; offset <= cardOrder.length; offset++) {
            const card = cardOrder[(start + step * offset + cardOrder.length * 4) % cardOrder.length];

            if (cardItems(card).length > 0) {
                focusedCard = card;
                focusedIndex = Math.min(focusedIndex, cardItems(card).length - 1);
                return;
            }
        }
    }

    // Tab / Shift+Tab: one ring of stops in page order: the quest, the action
    // buttons, then every tab or card that has something. A page starts on its
    // first button, so Shift+Tab is the quest.
    function cycleFocus(step) {
        const stops = (!isPlace && cardItems("quest").length > 0 ? [{ card: "quest", index: 0 }] : []).concat(actions.map((action, index) => ({
                    card: "",
                    index: index
                }))).concat(cardOrder.filter(card => cardItems(card).length > 0).map(card => ({
                        card: card,
                        index: 0
                    })));

        if (stops.length === 0)
            return;

        const current = stops.findIndex(stop => stop.card === focusedCard && (stop.card.length > 0 || stop.index === actionIndex));
        const next = stops[(Math.max(0, current) + step + stops.length) % stops.length];

        focusedCard = next.card;
        if (next.card.length > 0)
            focusedIndex = 0;
        else
            actionIndex = next.index;
    }

    function moveFile(step) {
        const block = blocks.find(candidate => candidate.id === focusedCard);

        // Up from the first entry is the short way to the folder's last line.
        if (step < 0 && focusedIndex === 0 && block && folderRest(block) > 0) {
            focusedIndex = focusedItems.length - 1;
            return;
        }
        focusedIndex = Math.max(0, Math.min(focusedItems.length - 1, focusedIndex + step));
    }

    // --- Ctrl+/ find on page ------------------------------------------------
    // Fuzzy over every clickable item on the page. Ranked: substring beats
    // scattered letters, earlier beats later, and the card that had focus
    // when the search started wins ties ("search where I am first").
    property string findHomeCard: ""
    property var findMatches: []
    property int findPosition: 0

    function startFind() {
        findHomeCard = focusedCard;
        findMatches = [];
        findPosition = 0;
    }

    function itemText(item) {
        return [item.label, item.title, item.text, item.host, item.detail, item.page, item.day, item.path ? String(item.path).replace(/^.*\//, "") : ""].filter(part => part).join(" ");
    }

    // Higher is better; 0 = no match. Subsequence match, so "dv" finds "dev".
    function fuzzyScore(text, query) {
        const haystack = text.toLowerCase();
        const needle = query.toLowerCase();
        const at = haystack.indexOf(needle);

        if (at >= 0)
            return 1000 - at + (at === 0 || /[\s\/._-]/.test(haystack[at - 1]) ? 200 : 0);

        let position = 0;
        let gaps = 0;

        for (const character of needle) {
            const next = haystack.indexOf(character, position);
            if (next < 0)
                return 0;
            gaps += next - position;
            position = next + 1;
        }
        return Math.max(1, 500 - gaps);
    }

    function find(query) {
        const text = String(query || "").trim();
        const matches = [];

        if (text.length > 0) {
            for (const card of cardOrder) {
                const items = cardItems(card);

                for (let index = 0; index < items.length; index++) {
                    const score = fuzzyScore(itemText(items[index]), text);

                    if (score > 0)
                        matches.push({
                            card: card,
                            index: index,
                            score: score + (card === findHomeCard ? 150 : 0)
                        });
                }
            }
            matches.sort((left, right) => right.score - left.score);
        }

        findMatches = matches;
        findPosition = 0;
        showMatch();
    }

    // Down / Up while finding: next / previous match.
    function stepMatch(step) {
        if (findMatches.length === 0)
            return;
        findPosition = (findPosition + step + findMatches.length) % findMatches.length;
        showMatch();
    }

    function showMatch() {
        const match = findMatches[findPosition];

        if (match) {
            focusedCard = match.card;
            focusedIndex = match.index;
        }
    }

    // Apps blocks lay their items out in a row, not a column.
    function focusedCardIsRow() {
        const block = blocks.find(candidate => candidate.id === focusedCard);
        return block !== undefined && block.type === "apps";
    }

    function canMoveInRow(step) {
        const next = focusedIndex + step;
        return next >= 0 && next < focusedItems.length;
    }

    function focusedItem() {
        return focusedItems[focusedIndex] || null;
    }

    function isFileSelected(card, index) {
        return focusedCard === card && focusedIndex === index;
    }

    // Keep the selected row on screen inside the Flickable.
    function ensureVisible(item) {
        const top = item.mapToItem(column, 0, 0).y;
        const bottom = top + item.height;

        // Near the top (the buttons under the header): go all the way up so
        // the project name and description come back too.
        if (top < contentY)
            contentY = top < height / 2 ? 0 : Math.max(0, top - 12);
        else if (bottom > contentY + height)
            contentY = Math.min(contentHeight - height, bottom - height + 12);
    }

    contentWidth: width
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // A new project starts at the top, with the editor action selected.
    onProjectChanged: {
        returnTo = null;
        contentY = 0;
        actionIndex = 0;
        focusedCard = "";
        fileTab = "recent";
    }

    function runAction(action) {
        if (!project || !action)
            return;

        if (action.kind === "editor")
            service.openInEditor(project, "", action.editor);
        else if (action.kind === "folder")
            service.openFolder(project, "");
        else if (action.kind === "terminal")
            service.openTerminal(project);
        else if (action.kind === "link")
            service.openLink(project, action.link);
    }

    function buildActions() {
        if (!project)
            return [];

        // A place has no editor: its folder (if any) and links.
        if (isPlace) {
            const placeActions = project.path ? [{
                    kind: "folder",
                    icon: "󰉋",
                    label: "Folder",
                    hint: "^O"
                }, {
                    kind: "terminal",
                    icon: "󰆍",
                    label: "Terminal",
                    hint: "^T"
                }] : [];

            return placeActions.concat(project.links.map(link => ({
                        kind: "link",
                        link: link,
                        icon: "󰌷",
                        label: link.name,
                        hint: ""
                    })));
        }

        const current = editorName();
        const list = [{
                kind: "editor",
                editor: current,
                icon: "󰈮",
                label: current,
                hint: "↵"
            }];

        list.push({
            kind: "folder",
            icon: "󰉋",
            label: "Folder",
            hint: "^O"
        });
        list.push({
            kind: "terminal",
            icon: "󰆍",
            label: "Terminal",
            hint: "^T"
        });

        const others = service.editorNames().filter(name => name !== current);

        for (let index = 0; index < others.length; index++)
            list.push({
                kind: "editor",
                editor: others[index],
                icon: "󰈮",
                label: others[index],
                hint: index === 0 ? "^E" : ""
            });

        for (const link of project.links)
            list.push({
                kind: "link",
                link: link,
                icon: "󰌷",
                label: link.name,
                hint: ""
            });

        return list;
    }

    Column {
        id: column

        width: rootPlacesDetail.width
        spacing: rootPlacesDetail.pt.pageGap
        visible: rootPlacesDetail.project !== null

        PlacesTop {
            id: top

            width: parent.width
            theme: rootPlacesDetail.theme
            service: rootPlacesDetail.service
            numbers: rootPlacesDetail.numbers
            questLogController: rootPlacesDetail.questLogController
            questSelected: rootPlacesDetail.focusedCard === "quest"
            onQuestSelectedChanged: {
                if (questSelected)
                    rootPlacesDetail.contentY = 0;
            }
            onQuestChosen: rootPlacesDetail.choose(rootPlacesDetail.cardItems("quest")[0])
        }

        // Action buttons. Tab / Shift+Tab move `actionIndex`, Enter runs it;
        // the panel owns the keys, this owns the list.
        Flow {
            visible: rootPlacesDetail.actions.length > 0
            width: parent.width
            spacing: 10

            Repeater {
                model: rootPlacesDetail.actions

                PlacesActionButton {
                    required property var modelData
                    required property int index

                    pt: rootPlacesDetail.pt
                    icon: modelData.icon
                    label: modelData.label
                    hint: modelData.hint
                    showHint: rootPlacesDetail.ctrlHeld
                    selected: rootPlacesDetail.focusedCard.length === 0 && index === rootPlacesDetail.actionIndex
                    iconFontFamily: rootPlacesDetail.theme.iconFontFamily
                    // Tab wrapping from the last file card lands here while the
                    // pane is scrolled down; bring the button back into view.
                    onSelectedChanged: {
                        if (selected)
                            rootPlacesDetail.ensureVisible(this);
                    }
                    onClicked: rootPlacesDetail.runAction(modelData)
                }
            }
        }

        PlacesFiles {
            id: files

            visible: !rootPlacesDetail.isPlace
            width: parent.width
            pt: rootPlacesDetail.pt
            detailPane: rootPlacesDetail
            showKeys: rootPlacesDetail.altHeld
            onChosen: item => rootPlacesDetail.choose(item)
        }

        // --- configured blocks: masonry segments, wide ones full width --------------
        Repeater {
            model: rootPlacesDetail.blockSegments

            Item {
                id: segment

                required property var modelData

                width: parent.width
                height: modelData.wide ? wideBlock.height : Math.max(leftColumn.implicitHeight, rightColumn.implicitHeight)

                PlacesBlock {
                    id: wideBlock

                    visible: segment.modelData.wide !== undefined
                    width: segment.width
                    pt: rootPlacesDetail.pt
                    service: rootPlacesDetail.service
                    detailPane: rootPlacesDetail
                    block: segment.modelData.wide || ({ id: "", type: "", title: "", items: [] })
                    iconFontFamily: rootPlacesDetail.theme.iconFontFamily
                    onActivated: item => rootPlacesDetail.choose(item)
                }

                Column {
                    id: leftColumn

                    visible: !segment.modelData.wide
                    width: rootPlacesDetail.halfWidth
                    spacing: rootPlacesDetail.pt.pageGap

                    Repeater {
                        model: segment.modelData.left || []

                        PlacesBlock {
                            required property var modelData

                            width: leftColumn.width
                            pt: rootPlacesDetail.pt
                            service: rootPlacesDetail.service
                            detailPane: rootPlacesDetail
                            block: modelData
                            iconFontFamily: rootPlacesDetail.theme.iconFontFamily
                            onActivated: item => rootPlacesDetail.choose(item)
                        }
                    }
                }

                Column {
                    id: rightColumn

                    visible: !segment.modelData.wide
                    x: rootPlacesDetail.halfWidth + rootPlacesDetail.pt.columnGap
                    width: rootPlacesDetail.halfWidth
                    spacing: rootPlacesDetail.pt.pageGap

                    Repeater {
                        model: segment.modelData.right || []

                        PlacesBlock {
                            required property var modelData

                            width: rightColumn.width
                            pt: rootPlacesDetail.pt
                            service: rootPlacesDetail.service
                            detailPane: rootPlacesDetail
                            block: modelData
                            iconFontFamily: rootPlacesDetail.theme.iconFontFamily
                            onActivated: item => rootPlacesDetail.choose(item)
                        }
                    }
                }
            }
        }

        Text {
            id: factsLine

            visible: !rootPlacesDetail.isPlace && text.length > 0
            width: parent.width
            text: rootPlacesDetail.factsText()
            color: rootPlacesDetail.pt.secondaryTextColor
            opacity: 0.7
            font.pixelSize: rootPlacesDetail.pt.quietPixelSize
            elide: Text.ElideRight
        }
    }

    // The empty corner of a place's page: the projects you were in last. Beside the
    // column, not in it, so the numbers keep their place.
    PlacesRecent {
        visible: rootPlacesDetail.isPlace && x > top.factsWidth + 24
        x: rootPlacesDetail.halfWidth + rootPlacesDetail.pt.columnGap
        width: rootPlacesDetail.halfWidth
        theme: rootPlacesDetail.theme
        service: rootPlacesDetail.service
        numbers: rootPlacesDetail.numbers
    }

    // How big it is, in one line.
    function factsText() {
        const parts = [];

        if (detail.fileCount > 0)
            parts.push(service.formatCount(detail.fileCount) + " files");
        if (stats && stats.total > 0)
            parts.push(service.formatCount(stats.total) + " lines", "mostly " + stats.rows.slice(0, 2).map(row => row.n).join(" and "));
        if (detail.commitCount > 0)
            parts.push(service.formatCount(detail.commitCount) + " commits in all");
        return parts.join("  ·  ");
    }

    function editorName() {
        const config = service.config || {};
        return (project && project.editor) || config.defaultEditor || "nvim";
    }

    function changeColor(status) {
        if (status.indexOf("D") >= 0)
            return pt.errorColor;
        if (status.indexOf("A") >= 0 || status === "??")
            return pt.successColor;
        return pt.warningColor;
    }

    function changeWord(status) {
        if (status.indexOf("D") >= 0)
            return "deleted";
        if (status.indexOf("R") >= 0)
            return "renamed";
        if (status.indexOf("U") >= 0)
            return "conflict";
        return status.indexOf("A") >= 0 || status === "??" ? "new" : "changed";
    }
}
