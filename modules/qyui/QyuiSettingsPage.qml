import QtQuick
import "../../components" as Components

// A page of plain settings. Up and Down select, Space flips, Left and Right
// adjust, R resets. All of it goes to settings.json; the theme picks it up from there.
Item {
    id: rootQyuiSettingsPage

    required property QtObject theme
    required property QtObject entrance
    required property var rows
    readonly property QtObject t: theme.modules.qyuiLook
    readonly property QtObject config: theme.config
    property int selectedIndex: 0

    function valueOf(row) {
        return row.target[row.prop];
    }

    function minimumOf(row) {
        return row.minimumFrom ? row.target[row.minimumFrom] : (row.minimum || 0);
    }

    function isModified(row) {
        return config.get(row.key, undefined) !== undefined;
    }

    // direction is -1 or 1. Space passes 1, which is what flips a switch.
    function adjust(direction) {
        const row = rows[selectedIndex];
        const value = valueOf(row);

        if (row.type === "bool") {
            config.set(row.key, !value);
        } else if (row.type === "int" || row.type === "slider") {
            config.set(row.key, Math.max(minimumOf(row), Math.min(row.maximum, value + direction * (row.step || 1))));
        } else if (row.type === "choice") {
            const count = row.options.length;

            config.set(row.key, row.options[(row.options.indexOf(value) + direction + count) % count]);
        }
    }

    Shortcut { sequence: "Up"; context: Qt.WindowShortcut; onActivated: rootQyuiSettingsPage.selectedIndex = Math.max(0, rootQyuiSettingsPage.selectedIndex - 1) }
    Shortcut { sequence: "Down"; context: Qt.WindowShortcut; onActivated: rootQyuiSettingsPage.selectedIndex = Math.min(rootQyuiSettingsPage.rows.length - 1, rootQyuiSettingsPage.selectedIndex + 1) }
    Shortcut { sequence: "Left"; context: Qt.WindowShortcut; onActivated: rootQyuiSettingsPage.adjust(-1) }
    Shortcut { sequence: "Right"; context: Qt.WindowShortcut; onActivated: rootQyuiSettingsPage.adjust(1) }
    Shortcut { sequence: "Space"; context: Qt.WindowShortcut; onActivated: rootQyuiSettingsPage.adjust(1) }
    Shortcut { sequence: "R"; context: Qt.WindowShortcut; onActivated: rootQyuiSettingsPage.config.unset(rootQyuiSettingsPage.rows[rootQyuiSettingsPage.selectedIndex].key) }

    Rectangle {
        id: card

        y: rootQyuiSettingsPage.t.headerHeight + rootQyuiSettingsPage.t.sectionSpacing
        width: parent.width
        height: Math.min(parent.height - y, rowColumn.height + rootQyuiSettingsPage.t.columnPadding * 2)
        radius: rootQyuiSettingsPage.t.columnRadius
        color: rootQyuiSettingsPage.t.columnColor
        border.width: 1
        border.color: rootQyuiSettingsPage.t.borderColor
        opacity: rootQyuiSettingsPage.entrance.shown(1)
        scale: rootQyuiSettingsPage.entrance.scale(1)
        transform: Translate {
            y: rootQyuiSettingsPage.entrance.rise(1)
        }
    }

    Flickable {
        anchors {
            fill: card
            margins: rootQyuiSettingsPage.t.columnPadding
        }
        opacity: card.opacity
        scale: card.scale
        transform: Translate {
            y: rootQyuiSettingsPage.entrance.rise(1)
        }
        clip: true
        contentHeight: rowColumn.height
        boundsBehavior: Flickable.StopAtBounds

        Components.QyGlide {
            tokens: rootQyuiSettingsPage.t
            width: rowColumn.width
            rowHeight: rootQyuiSettingsPage.t.settingRowHeight
            targetY: rootQyuiSettingsPage.selectedIndex * (rowHeight + rootQyuiSettingsPage.t.cardSpacing)
        }

        Column {
            id: rowColumn

            width: parent.width
            spacing: rootQyuiSettingsPage.t.cardSpacing

            Repeater {
                model: rootQyuiSettingsPage.rows

                QyuiSettingRow {
                    required property var modelData
                    required property int index

                    width: rowColumn.width
                    tokens: rootQyuiSettingsPage.t
                    row: modelData
                    value: rootQyuiSettingsPage.valueOf(modelData)
                    minimum: rootQyuiSettingsPage.minimumOf(modelData)
                    modified: rootQyuiSettingsPage.isModified(modelData)
                    selected: rootQyuiSettingsPage.selectedIndex === index

                    onSelectRequested: rootQyuiSettingsPage.selectedIndex = index
                    onValueRequested: value => rootQyuiSettingsPage.config.set(modelData.key, value)
                    onResetRequested: rootQyuiSettingsPage.config.unset(modelData.key)
                }
            }
        }
    }
}
