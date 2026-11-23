import QtQuick

// A page of plain settings. Up and Down select, Space flips, Left and Right
// adjust, R resets. All of it goes to settings.json; the theme picks it up from there.
Item {
    id: rootQyuiSettingsPage

    required property QtObject theme
    required property var rows
    readonly property QtObject t: theme.modules.qyui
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

    Flickable {
        anchors.fill: parent
        clip: true
        contentHeight: rowColumn.height
        boundsBehavior: Flickable.StopAtBounds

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
