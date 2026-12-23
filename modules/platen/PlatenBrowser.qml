import QtQuick

// F7: the sheets lying next to the machine. Type to narrow them down by name, tag or search
// word, arrows to choose, Enter takes one.
Rectangle {
    id: rootPlatenBrowser

    required property QtObject pt
    required property QtObject templates
    property bool shown: false
    property string currentName: ""
    property int selected: 0
    // Opened to start a project note: the calendars and the plain sheet stay out of the way.
    property bool projectsOnly: false
    // How much room there is on this screen.
    property real maxHeight: 900
    readonly property int cellWidth: pt.thumbWidth + 24
    readonly property int cellHeight: pt.thumbHeight + 76
    readonly property int perRow: 2
    readonly property var results: find(input.text, projectsOnly)

    signal chosen(string name)
    signal closed

    width: perRow * cellWidth + 48
    height: content.height + 56
    radius: 14
    color: pt.helpColor
    border.color: pt.helpLineColor
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: rootPlatenBrowser.pt.fadeDuration
        }
    }

    onResultsChanged: selected = Math.max(0, Math.min(selected, results.length - 1))

    function step(count) {
        const next = selected + count;

        if (next >= 0 && next < results.length)
            selected = next;
    }

    function open(name, onlyProjects) {
        projectsOnly = onlyProjects === true;
        currentName = projectsOnly ? "" : name;
        input.text = "";
        selected = Math.max(0, results.findIndex(entry => entry.name === name));
        shown = true;
        input.forceActiveFocus();
    }

    function close() {
        shown = false;
        closed();
    }

    // Every typed word must be somewhere in the template. Names that start with it come first.
    function find(query, onlyProjects): var {
        const typed = query.toLowerCase().split(/\s+/).filter(word => word.length > 0);
        const list = [];

        for (const name of templates.names) {
            const template = templates.named(name);
            if (onlyProjects && !(template.header && template.header.type === "project"))
                continue;
            const title = String(template.title || name);
            const tags = Array.isArray(template.tags) ? template.tags.map(String) : [];
            const words = Array.isArray(template.search) ? template.search.map(String) : [];
            const all = [name, title].concat(tags, words).join(" ").toLowerCase();

            if (!typed.every(word => all.includes(word)))
                continue;
            const first = typed.length === 0 ? "" : typed[0];
            const rank = title.toLowerCase().startsWith(first) || name.toLowerCase().startsWith(first) ? 0 : 1;

            list.push({ name: name, title: title, tags: tags.join(" "), rank: rank });
        }
        return list.sort((a, b) => a.rank - b.rank || a.title.localeCompare(b.title));
    }

    function take(index) {
        const entry = results[index];

        if (!entry)
            return;
        close();
        chosen(entry.name);
    }

    Column {
        id: content

        x: 24
        y: 28
        width: parent.width - 48
        spacing: 14

        GridView {
            id: grid

            width: parent.width
            height: Math.min(Math.ceil(count / rootPlatenBrowser.perRow) * cellHeight, Math.max(cellHeight, rootPlatenBrowser.maxHeight - 140))
            clip: true
            cellWidth: rootPlatenBrowser.cellWidth
            cellHeight: rootPlatenBrowser.cellHeight
            // The pages are only drawn while someone looks at them.
            model: rootPlatenBrowser.visible ? rootPlatenBrowser.results : []
            currentIndex: rootPlatenBrowser.selected

            delegate: Item {
                id: cell

                required property var modelData
                required property int index
                readonly property bool isSelected: index === rootPlatenBrowser.selected

                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: 10
                    color: cell.isSelected ? rootPlatenBrowser.pt.helpLineColor : "transparent"
                    border.width: cell.isSelected ? 2 : 0
                    border.color: rootPlatenBrowser.pt.helpKeyColor
                }

                Item {
                    x: 12
                    y: 12
                    width: rootPlatenBrowser.pt.thumbWidth
                    height: rootPlatenBrowser.pt.thumbHeight
                    clip: true

                    PlatenView {
                        id: page

                        width: 960
                        height: rootPlatenBrowser.pt.thumbHeight / scale
                        scale: rootPlatenBrowser.pt.thumbWidth / width
                        transformOrigin: Item.TopLeft
                        thumbnail: true
                        animated: false
                        pt: rootPlatenBrowser.pt
                        template: rootPlatenBrowser.templates.named(cell.modelData.name)
                        seed: 3 + cell.index * 7

                        Component.onCompleted: load(String(template.text || ""))
                    }
                }
                Text {
                    x: 16
                    y: rootPlatenBrowser.pt.thumbHeight + 18
                    text: cell.modelData.title.toUpperCase() + (cell.modelData.name === rootPlatenBrowser.currentName ? "  \u2022" : "")
                    color: rootPlatenBrowser.pt.helpKeyColor
                    font.family: rootPlatenBrowser.pt.calendarCapsFamily
                    font.pixelSize: 23
                    font.letterSpacing: 2
                }
                Text {
                    x: 16
                    y: rootPlatenBrowser.pt.thumbHeight + 45
                    width: parent.width - 32
                    elide: Text.ElideRight
                    text: cell.modelData.tags
                    color: rootPlatenBrowser.pt.helpTextColor
                    font.pixelSize: 14
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: rootPlatenBrowser.take(cell.index)
                }
            }
        }
        Text {
            width: parent.width
            visible: rootPlatenBrowser.results.length === 0
            wrapMode: Text.Wrap
            text: "No template matches. To add one, put a JSON file in ~/.config/qreep/platen; copy project.json from Qreep's modules/platen/templates to start."
            color: rootPlatenBrowser.pt.helpTextColor
            font.pixelSize: 15
        }
        Rectangle {
            width: parent.width
            height: 1
            color: rootPlatenBrowser.pt.helpLineColor
        }
        // Last, so it stays where it is while the results above it change.
        TextInput {
            id: input

            width: parent.width
            color: rootPlatenBrowser.pt.helpKeyColor
            selectionColor: rootPlatenBrowser.pt.selectionColor
            font.family: rootPlatenBrowser.pt.fontFamily
            font.pixelSize: 28
            clip: true

            onTextChanged: rootPlatenBrowser.selected = 0
            Keys.onPressed: event => {
                event.accepted = true;
                if (event.key === Qt.Key_Escape || event.key === Qt.Key_F7)
                    rootPlatenBrowser.close();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    rootPlatenBrowser.take(rootPlatenBrowser.selected);
                else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab)
                    rootPlatenBrowser.step(1);
                else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab)
                    rootPlatenBrowser.step(-1);
                else if (event.key === Qt.Key_Down)
                    rootPlatenBrowser.step(rootPlatenBrowser.perRow);
                else if (event.key === Qt.Key_Up)
                    rootPlatenBrowser.step(-rootPlatenBrowser.perRow);
                else
                    event.accepted = false;
            }

            Text {
                visible: input.text.length === 0
                text: rootPlatenBrowser.projectsOnly ? "Which project?" : "Which sheet?"
                color: rootPlatenBrowser.pt.helpTextColor
                opacity: 0.55
                font: input.font
            }
        }
    }
}
