import QtQuick

// One configured block: documents and folders as file rows, apps as icon
// tiles. Unknown types say so instead of vanishing. Keyboard selection comes
// from the detail pane (isFileSelected), clicks go through `activated`.
PlacesSection {
    id: rootPlacesBlock

    required property QtObject service
    required property QtObject detailPane
    required property var block
    property string iconFontFamily: ""

    signal activated(var item)

    // Live for calendar and todos, the config list for the rest.
    readonly property var items: service.blockItems(block)
    readonly property bool listType: block.type === "documents" || block.type === "folders" || block.type === "folder" || block.type === "ssh" || block.type === "usb" || block.type === "smb"

    // A row of app icons needs no heading, unless someone chose one.
    title: block.type === "apps" && block.title === service.defaultBlockTitle("apps") ? "" : block.title
    subtitle: subtitleText()
    shortcut: detailPane.shortcutFor(block.id)
    showKey: detailPane.altHeld
    focused: detailPane.focusedCard === block.id

    // Everything that is a list. A folder's contents fill two columns, top to bottom,
    // so the arrows still walk them in order.
    Grid {
        id: grid

        visible: rootPlacesBlock.listType && rootPlacesBlock.items.length > 0
        flow: Grid.TopToBottom
        columns: rootPlacesBlock.block.type === "folder" ? 2 : 1
        rows: Math.max(1, Math.ceil(rootPlacesBlock.items.length / columns))
        columnSpacing: 16

        Repeater {
            model: rootPlacesBlock.listType ? rootPlacesBlock.items : []

            PlacesFileRow {
                id: listRow

                required property var modelData
                required property int index
                readonly property bool ssh: modelData.kind === "ssh"
                readonly property bool prod: ssh && rootPlacesBlock.service.sshLevel(modelData) === "prod"
                readonly property string reach: ssh ? rootPlacesBlock.service.sshReachable[modelData.host] ?? "" : ""

                width: (rootPlacesBlock.width - (grid.columns - 1) * grid.columnSpacing) / grid.columns
                pt: rootPlacesBlock.pt
                // Servers and shares are on or off: a light says that better than an icon.
                light: ssh || modelData.kind === "smb"
                lit: ssh ? reach === "up" : modelData.mounted === true
                faded: reach === "down"
                tag: modelData.kind === "folder" ? "󰉋" : modelData.kind === "usb" ? "󰕓" : rootPlacesBlock.fileGlyph(modelData.path)
                path: modelData.label
                // prod: from kitty's ssh.conf, see sshLevel.
                pathColor: prod ? rootPlacesBlock.pt.errorColor : rootPlacesBlock.pt.primaryTextColor
                trailing: prod ? "prod" : modelData.kind === "smb" ? (modelData.mounted ? "mounted" : "") : modelData.kind === "usb" ? modelData.detail : modelData.time ? rootPlacesBlock.service.ago(modelData.time) : ""
                more: ssh ? modelData.detail : modelData.kind === "smb" ? modelData.user : ""
                selected: rootPlacesBlock.detailPane.isFileSelected(rootPlacesBlock.block.id, index)
                onSelectedChanged: {
                    if (selected)
                        rootPlacesBlock.detailPane.ensureVisible(this);
                }
                onClicked: rootPlacesBlock.activated(modelData)
            }
        }
    }

    // folder: what did not fit under "limit". Click or Enter opens the folder itself;
    // for the arrows it is the entry after the last one.
    Rectangle {
        readonly property int more: rootPlacesBlock.detailPane.folderRest(rootPlacesBlock.block)
        readonly property bool selected: more > 0 && rootPlacesBlock.detailPane.isFileSelected(rootPlacesBlock.block.id, rootPlacesBlock.items.length)

        onSelectedChanged: {
            if (selected)
                rootPlacesBlock.detailPane.ensureVisible(this);
        }

        visible: more > 0
        width: parent.width
        height: rootPlacesBlock.pt.pageRowHeight
        radius: rootPlacesBlock.pt.rowRadius
        color: selected ? rootPlacesBlock.pt.selectedRowColor : moreMouse.containsMouse ? rootPlacesBlock.pt.hoveredRowColor : "transparent"

        Text {
            anchors {
                left: parent.left
                leftMargin: 10
                verticalCenter: parent.verticalCenter
            }
            text: "and " + parent.more + " more: open the folder"
            color: parent.selected ? rootPlacesBlock.pt.primaryTextColor : rootPlacesBlock.pt.secondaryTextColor
            font.pixelSize: rootPlacesBlock.pt.quietPixelSize
        }

        MouseArea {
            id: moreMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rootPlacesBlock.activated({ kind: "folder", path: rootPlacesBlock.block.path })
        }
    }

    // apps: icon above name, selected tile outlined like a file row.
    Flow {
        visible: rootPlacesBlock.block.type === "apps"
        width: parent.width
        spacing: 8

        Repeater {
            model: rootPlacesBlock.block.type === "apps" ? rootPlacesBlock.items : []

            Rectangle {
                id: appTile

                required property var modelData
                required property int index
                readonly property var entry: rootPlacesBlock.service.appEntry(modelData.id)
                readonly property bool selected: rootPlacesBlock.detailPane.isFileSelected(rootPlacesBlock.block.id, index)

                width: rootPlacesBlock.pt.appTileWidth
                height: rootPlacesBlock.pt.appIconSize + 48
                radius: rootPlacesBlock.pt.rowRadius
                color: selected ? rootPlacesBlock.pt.selectedRowColor : (tileMouse.containsMouse ? rootPlacesBlock.pt.hoveredRowColor : "transparent")
                border.width: selected ? 1 : 0
                border.color: rootPlacesBlock.pt.selectedBorderColor
                opacity: entry ? 1 : 0.5

                onSelectedChanged: {
                    if (selected)
                        rootPlacesBlock.detailPane.ensureVisible(this);
                }

                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 10
                    width: rootPlacesBlock.pt.appIconSize
                    height: width
                    sourceSize.width: width * 2
                    sourceSize.height: width * 2
                    source: rootPlacesBlock.service.appIcon(appTile.modelData.id)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }

                Text {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        margins: 6
                    }
                    horizontalAlignment: Text.AlignHCenter
                    text: appTile.entry ? appTile.entry.name : appTile.modelData.id + " ?"
                    color: rootPlacesBlock.pt.primaryTextColor
                    font.pixelSize: rootPlacesBlock.pt.quietPixelSize
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: tileMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootPlacesBlock.activated(appTile.modelData)
                }
            }
        }
    }

    // calendar: a day heading whenever the day changes, then time + title.
    Repeater {
        model: rootPlacesBlock.block.type === "calendar" ? rootPlacesBlock.items : []

        Column {
            id: eventItem

            required property var modelData
            required property int index
            readonly property bool newDay: index === 0 || rootPlacesBlock.items[index - 1].day !== modelData.day

            width: parent.width
            spacing: 2

            Text {
                visible: eventItem.newDay
                topPadding: eventItem.index === 0 ? 0 : 6
                text: eventItem.modelData.day
                color: rootPlacesBlock.pt.secondaryTextColor
                leftPadding: 10
                font.pixelSize: rootPlacesBlock.pt.quietPixelSize
            }

            PlacesFileRow {
                pt: rootPlacesBlock.pt
                tag: eventItem.modelData.allDay ? "󰃭" : "󰥔"
                tagColor: rootPlacesBlock.pt.accentColor
                path: eventItem.modelData.time + "   " + eventItem.modelData.title
                more: eventItem.modelData.location
                selected: rootPlacesBlock.detailPane.isFileSelected(rootPlacesBlock.block.id, eventItem.index)
                onSelectedChanged: {
                    if (selected)
                        rootPlacesBlock.detailPane.ensureVisible(this);
                }
                onClicked: rootPlacesBlock.activated(eventItem.modelData)
            }
        }
    }

    // todos: state tag, the task, and the page it lives on.
    Repeater {
        model: rootPlacesBlock.block.type === "todos" ? rootPlacesBlock.items : []

        PlacesFileRow {
            required property var modelData
            required property int index

            pt: rootPlacesBlock.pt
            tag: modelData.state === "NOW" || modelData.state === "DOING" ? "󰐊" : modelData.state === "LATER" || modelData.state === "WAITING" ? "󰔟" : "☐"
            tagColor: modelData.state === "NOW" || modelData.state === "DOING" ? rootPlacesBlock.pt.warningColor : modelData.state === "TODO" ? rootPlacesBlock.pt.accentColor : rootPlacesBlock.pt.secondaryTextColor
            path: modelData.text
            more: modelData.page
            selected: rootPlacesBlock.detailPane.isFileSelected(rootPlacesBlock.block.id, index)
            onSelectedChanged: {
                if (selected)
                    rootPlacesBlock.detailPane.ensureVisible(this);
            }
            onClicked: rootPlacesBlock.activated(modelData)
        }
    }

    Text {
        visible: rootPlacesBlock.items.length === 0
        width: parent.width
        text: rootPlacesBlock.emptyText()
        color: rootPlacesBlock.pt.secondaryTextColor
        font.pixelSize: rootPlacesBlock.pt.quietPixelSize
        wrapMode: Text.Wrap
    }

    // Only what the page's big numbers do not say already.
    function subtitleText() {
        if (block.type === "calendar")
            return "next " + block.days + (block.days === 1 ? " day" : " days");
        if (block.type === "folder")
            return service.shortPath(block.path);
        return "";
    }

    function emptyText() {
        if (block.type === "usb")
            return "No USB drive plugged in.";
        if (block.type === "smb")
            return "No shares listed: add \"shares\": [{ \"name\", \"url\": \"smb://host/share\", \"user\", \"domain\" }].";
        if (["documents", "folders", "folder", "apps", "calendar", "todos", "ssh"].indexOf(block.type) < 0)
            return "Unknown block type \"" + block.type + "\" (not built yet, or a typo).";
        if (block.type === "calendar")
            return "Nothing on the calendar for the next " + block.days + (block.days === 1 ? " day." : " days.");
        if (block.type === "todos")
            return "No open todos. Either very productive or very forgetful.";
        if (block.type === "ssh")
            return block.fromSshConfig ? "No hosts in ~/.ssh/config (wildcards and git-only hosts are skipped)." : "No hosts listed.";
        if (block.type === "folder")
            return block.path ? "Empty, or not there: " + service.shortPath(block.path) : "A folder block needs \"path\".";
        return "Nothing listed yet: add \"items\" in places.json.";
    }

    function fileGlyph(path) {
        const extension = String(path).replace(/^.*\./, "").toLowerCase();

        if (extension === "pdf")
            return "󰈦";
        if (["doc", "docx", "odt", "rtf"].indexOf(extension) >= 0)
            return "󰈬";
        if (["xls", "xlsx", "ods", "csv"].indexOf(extension) >= 0)
            return "󰈛";
        if (["png", "jpg", "jpeg", "svg", "webp", "gif"].indexOf(extension) >= 0)
            return "󰈟";
        if (extension === "md")
            return "󰍔";
        return "󰈙";
    }
}
