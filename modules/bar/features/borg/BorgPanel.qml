import QtQuick
import Quickshell
import "../../../../components" as Components

// The Borg pill's one surface. Idle: borg-pulse's status card (target, repo,
// last backup, archive). During a backup, and for a moment after it ends: the
// progress. Always: Check again and Back up now, so nothing hides behind a
// right click any more.
//
// Opened by a click it takes focus (Escape or a click elsewhere closes it).
// Opened by a starting backup it does not, so it never steals your typing.
PopupWindow {
    id: rootBorgPanel

    required property QtObject theme
    required property QtObject service
    property Item anchorItem
    // The full backup card (modules/backup), when the shell has one.
    property var backupController: null

    readonly property QtObject bt: theme.modules.bar.borg
    readonly property bool running: service.backupState === "running"
    // The progress view stays up through the short hide delay after a backup
    // ends, so the result is readable; after that the panel is a status card.
    readonly property bool showsProgress: running || service.backupPanelHideTimer.running
    readonly property string progressClass: service.backupState === "success" ? "ok" : service.backupState === "error" || service.backupState === "failed" ? "error" : "warning"
    readonly property string stateClass: showsProgress ? progressClass : service.className

    // borg-pulse's rows: the first three are icon, title and status line.
    readonly property var rows: rowList(service.tooltip)
    readonly property bool hasHero: rows.length >= 3 && rows[0].text && rows[1].text && rows[2].text
    readonly property var heroIconRow: hasHero ? rows[0] : ({ text: "", size: 36, color: "{{primary}}" })
    readonly property var heroTitleRow: hasHero ? rows[1] : ({ text: "WE ARE THE BORG", bold: true, color: "{{on_surface}}" })
    readonly property var heroStatusRow: hasHero ? rows[2] : ({ text: service.status, color: "{{on_surface_variant}}" })
    readonly property var detailRows: hasHero ? rows.slice(3) : rows

    color: "transparent"
    grabFocus: service.panelGrabsFocus
    visible: false
    implicitWidth: Math.max(bt.tooltipWidth, bt.progressWidth)
    implicitHeight: layout.implicitHeight + theme.modules.bar.tooltip.verticalPadding * 2

    anchor {
        item: rootBorgPanel.anchorItem
        rect.x: rootBorgPanel.anchorItem ? rootBorgPanel.anchorItem.width / 2 - rootBorgPanel.width / 2 : 0
        rect.y: rootBorgPanel.anchorItem ? rootBorgPanel.theme.modules.bar.popupY(rootBorgPanel.anchorItem.height, rootBorgPanel.height, rootBorgPanel.theme.modules.bar.tooltip.offsetY) : 0
    }

    // Visibility is set by hand, not bound: a focus-grabbing popup closes
    // itself on an outside click, which would break a binding for good.
    function sync() {
        visible = service.backupPanelOpen && anchorItem !== null && anchorItem.visible;
    }

    Component.onCompleted: sync()
    onVisibleChanged: {
        if (!visible && service.backupPanelOpen)
            service.hideProgress();
    }

    Connections {
        target: rootBorgPanel.service

        function onBackupPanelOpenChanged() {
            rootBorgPanel.sync();
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: rootBorgPanel.visible
        onActivated: rootBorgPanel.service.hideProgress()
    }

    Rectangle {
        anchors.fill: parent
        radius: rootBorgPanel.theme.modules.bar.tooltip.radius
        color: rootBorgPanel.theme.modules.bar.tooltip.backgroundColor
        border.width: rootBorgPanel.theme.modules.bar.tooltip.borderWidth
        border.color: rootBorgPanel.bt.classColor(rootBorgPanel.stateClass)

        Column {
            id: layout

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootBorgPanel.theme.modules.bar.tooltip.padding
            }
            spacing: rootBorgPanel.bt.progressRowSpacing

            // --- hero: icon, title, one line --------------------------------
            Row {
                width: parent.width
                spacing: rootBorgPanel.bt.tooltipHeroSpacing

                Text {
                    id: heroIcon

                    width: rootBorgPanel.bt.tooltipHeroIconWidth
                    height: width
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootBorgPanel.showsProgress ? rootBorgPanel.iconForState(rootBorgPanel.service.backupState) : String(rootBorgPanel.heroIconRow.text || "")
                    color: rootBorgPanel.showsProgress ? rootBorgPanel.bt.classColor(rootBorgPanel.progressClass) : rootBorgPanel.bt.tokenColor(rootBorgPanel.heroIconRow.color)
                    font.family: rootBorgPanel.theme.iconFontFamily
                    font.pixelSize: rootBorgPanel.showsProgress ? rootBorgPanel.bt.progressIconPixelSize : rootBorgPanel.rowSize(rootBorgPanel.heroIconRow)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    transformOrigin: Item.Center

                    // Breathes while the backup runs.
                    SequentialAnimation {
                        running: rootBorgPanel.running && rootBorgPanel.visible
                        loops: Animation.Infinite
                        onRunningChanged: {
                            if (!running)
                                heroIcon.scale = 1;
                        }

                        NumberAnimation {
                            target: heroIcon
                            property: "scale"
                            from: 1
                            to: 1.13
                            duration: 520
                            easing.type: Easing.InOutCubic
                        }

                        NumberAnimation {
                            target: heroIcon
                            property: "scale"
                            from: 1.13
                            to: 1
                            duration: 520
                            easing.type: Easing.InOutCubic
                        }
                    }
                }

                Column {
                    width: parent.width - heroIcon.width - parent.spacing
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: rootBorgPanel.bt.tooltipHeroTextSpacing

                    Text {
                        width: parent.width
                        text: rootBorgPanel.showsProgress ? rootBorgPanel.progressTitle() : String(rootBorgPanel.heroTitleRow.text || "")
                        color: rootBorgPanel.bt.tokenColor(rootBorgPanel.showsProgress ? "{{on_surface}}" : rootBorgPanel.heroTitleRow.color)
                        font.pixelSize: rootBorgPanel.showsProgress ? rootBorgPanel.bt.progressTitlePixelSize : rootBorgPanel.rowSize(rootBorgPanel.heroTitleRow)
                        font.weight: Font.DemiBold
                        horizontalAlignment: rootBorgPanel.showsProgress ? Text.AlignLeft : Text.AlignHCenter
                        wrapMode: Text.Wrap
                    }

                    Text {
                        width: parent.width
                        text: rootBorgPanel.showsProgress ? rootBorgPanel.progressSubtitle() : String(rootBorgPanel.heroStatusRow.text || "")
                        color: rootBorgPanel.bt.tokenColor(rootBorgPanel.showsProgress ? "{{on_surface_variant}}" : rootBorgPanel.heroStatusRow.color)
                        font.pixelSize: rootBorgPanel.showsProgress ? rootBorgPanel.bt.progressMetaPixelSize : rootBorgPanel.rowSize(rootBorgPanel.heroStatusRow)
                        horizontalAlignment: rootBorgPanel.showsProgress ? Text.AlignLeft : Text.AlignHCenter
                        wrapMode: Text.Wrap
                    }
                }
            }

            // --- idle: borg-pulse's detail rows ------------------------------
            Repeater {
                model: rootBorgPanel.showsProgress ? [] : rootBorgPanel.detailRows

                delegate: Item {
                    required property var modelData
                    readonly property bool isBlank: Boolean(modelData.blank)
                    readonly property bool rowHasColumns: Boolean(modelData.columns && modelData.columns.length >= 2)
                    readonly property var firstColumn: rowHasColumns ? modelData.columns[0] : ({})
                    readonly property var secondColumn: rowHasColumns ? modelData.columns[1] : ({})

                    width: layout.width
                    height: isBlank ? rootBorgPanel.bt.tooltipBlankHeight : rowHasColumns ? columnsRow.implicitHeight : textRow.implicitHeight

                    Text {
                        id: textRow

                        width: parent.width
                        visible: !parent.isBlank && !parent.rowHasColumns
                        text: String(parent.modelData.text || "")
                        color: rootBorgPanel.bt.tokenColor(parent.modelData.color)
                        font.pixelSize: rootBorgPanel.rowSize(parent.modelData)
                        font.weight: parent.modelData.bold ? Font.DemiBold : Font.Normal
                        horizontalAlignment: rootBorgPanel.rowAlign(parent.modelData.align)
                        wrapMode: Text.Wrap
                    }

                    Row {
                        id: columnsRow

                        width: parent.width
                        visible: !parent.isBlank && parent.rowHasColumns
                        spacing: rootBorgPanel.bt.tooltipColumnGap

                        Text {
                            width: rootBorgPanel.bt.tooltipLabelWidth
                            text: String(parent.parent.firstColumn.text || "")
                            color: rootBorgPanel.bt.tokenColor(parent.parent.firstColumn.color)
                            font.pixelSize: rootBorgPanel.rowSize(parent.parent.firstColumn)
                            horizontalAlignment: Text.AlignRight
                        }

                        Text {
                            width: parent.width - rootBorgPanel.bt.tooltipLabelWidth - parent.spacing
                            text: String(parent.parent.secondColumn.text || "")
                            color: rootBorgPanel.bt.tokenColor(parent.parent.secondColumn.color)
                            font.pixelSize: rootBorgPanel.rowSize(parent.parent.secondColumn)
                            wrapMode: Text.WrapAnywhere
                        }
                    }
                }
            }

            // --- backup: progress rows ---------------------------------------
            Repeater {
                model: rootBorgPanel.showsProgress ? rootBorgPanel.progressRows() : []

                delegate: Row {
                    required property var modelData

                    width: layout.width
                    spacing: rootBorgPanel.bt.progressColumnGap
                    visible: String(modelData.value || "").length > 0

                    Text {
                        width: rootBorgPanel.bt.progressLabelWidth
                        text: String(parent.modelData.label || "")
                        color: rootBorgPanel.bt.tokenColor("{{on_surface_variant}}")
                        font.pixelSize: rootBorgPanel.bt.progressBodyPixelSize
                        horizontalAlignment: Text.AlignRight
                    }

                    Text {
                        width: parent.width - rootBorgPanel.bt.progressLabelWidth - parent.spacing
                        text: String(parent.modelData.value || "")
                        color: rootBorgPanel.bt.tokenColor(parent.modelData.color || "{{on_surface}}")
                        font.pixelSize: rootBorgPanel.bt.progressBodyPixelSize
                        elide: Text.ElideMiddle
                    }
                }
            }

            // --- actions: what used to hide behind left and right click ------
            Item {
                width: parent.width
                height: rootBorgPanel.theme.modules.qyui.buttonHeight + rootBorgPanel.bt.panelActionsGap

                Row {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: rootBorgPanel.bt.panelActionsSpacing

                    Components.QyButton {
                        visible: rootBorgPanel.backupController !== null
                        tokens: rootBorgPanel.theme.modules.qyui
                        icon: "󰋼"
                        text: "Details"

                        onClicked: {
                            rootBorgPanel.service.hideProgress();
                            rootBorgPanel.backupController.show();
                        }
                    }

                    Components.QyButton {
                        tokens: rootBorgPanel.theme.modules.qyui
                        icon: "󰑐"
                        text: "Check again"
                        enabled: !rootBorgPanel.running

                        onClicked: rootBorgPanel.service.refreshWithPulse()
                    }

                    Components.QyButton {
                        tokens: rootBorgPanel.theme.modules.qyui
                        icon: "󰁯"
                        text: rootBorgPanel.running ? "Backing up…" : "Back up now"
                        checked: rootBorgPanel.running
                        enabled: !rootBorgPanel.running

                        onClicked: rootBorgPanel.service.runBackup()
                    }
                }
            }
        }
    }

    function rowList(tooltip) {
        const source = tooltip && tooltip.rows;
        const result = [];

        if (!source || source.length === undefined)
            return result;
        for (let index = 0; index < source.length; index++)
            result.push(source[index]);
        return result;
    }

    function rowSize(row) {
        return Number(row.size || service.tooltip.default_size || theme.modules.bar.tooltip.contentPixelSize);
    }

    function rowAlign(align) {
        return align === "center" ? Text.AlignHCenter : align === "right" ? Text.AlignRight : Text.AlignLeft;
    }

    function progressTitle() {
        switch (service.backupState) {
        case "success":
            return "Borg backup complete";
        case "error":
        case "failed":
            return "Borg backup failed";
        default:
            return "Borg backup running";
        }
    }

    function progressSubtitle() {
        const profile = service.backupProfile.length > 0 ? service.backupProfile : "unknown";
        const archive = service.backupArchive.length > 0 ? service.backupArchive : "no archive yet";

        return profile + " - " + archive;
    }

    function progressRows() {
        return [
            { label: "Message", value: service.backupMessage },
            { label: "Files", value: service.backupFiles > 0 ? String(service.backupFiles) : "" },
            { label: "Current", value: shortPath(service.backupCurrentPath) },
            { label: "Last", value: shortPath(service.backupLastFilePath) },
            { label: "Original", value: formatBytes(service.backupOriginalSize) },
            { label: "Deduped", value: formatBytes(service.backupDeduplicatedSize) },
            { label: "Exit", value: service.backupRc >= 0 ? String(service.backupRc) : "", color: progressClass === "error" ? "{{error}}" : "{{success}}" }
        ];
    }

    function iconForState(state) {
        switch (state) {
        case "success":
            return "󰄬";
        case "error":
        case "failed":
            return "󰅚";
        default:
            return "";
        }
    }

    function shortPath(path) {
        const value = String(path || "");
        const limit = bt.progressMaxPathLength;

        return value.length <= limit ? value : "..." + value.slice(value.length - limit);
    }

    function formatBytes(value) {
        const bytes = Number(value || 0);

        if (!Number.isFinite(bytes) || bytes <= 0)
            return "";

        const units = ["B", "KiB", "MiB", "GiB", "TiB"];
        let size = bytes;
        let unitIndex = 0;

        while (size >= 1024 && unitIndex < units.length - 1) {
            size = size / 1024;
            unitIndex++;
        }
        return size.toFixed(unitIndex === 0 ? 0 : 1) + " " + units[unitIndex];
    }
}
