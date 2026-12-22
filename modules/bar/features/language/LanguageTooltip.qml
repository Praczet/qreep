import QtQuick

// The keyboard pill's hover card: the active layout by name, every configured layout
// as a chip with the active one lit (a click steps to the next), the keyboard Hyprland
// treats as main, and what the xkb options do, in words.
Column {
    id: rootLanguageTooltip

    required property QtObject lt
    required property QtObject service

    readonly property var layouts: String(service.layoutName).split(",").map(code => code.trim()).filter(code => code.length > 0)

    spacing: 12
    width: lt.tooltipWidth

    Column {
        width: parent.width
        spacing: 3

        Text {
            width: parent.width
            text: rootLanguageTooltip.service.available ? rootLanguageTooltip.service.activeKeymap : "No keyboard"
            textFormat: Text.PlainText
            color: rootLanguageTooltip.service.available ? rootLanguageTooltip.lt.tooltipTextColor : rootLanguageTooltip.lt.tooltipWarningColor
            font.pixelSize: rootLanguageTooltip.lt.tooltipNumberPixelSize
            font.weight: Font.Light
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: rootLanguageTooltip.service.available ? rootLanguageTooltip.keyboardText(rootLanguageTooltip.service.keyboardName) : rootLanguageTooltip.service.lastError
            textFormat: Text.PlainText
            color: rootLanguageTooltip.lt.tooltipDimColor
            font.pixelSize: rootLanguageTooltip.lt.tooltipBodyPixelSize
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 2
        }
    }

    // Every layout; the lit one is in use, in the order a click walks them.
    Row {
        visible: rootLanguageTooltip.layouts.length > 1
        spacing: 6

        Repeater {
            model: rootLanguageTooltip.layouts

            Rectangle {
                id: chip

                required property string modelData

                readonly property bool active: modelData.toUpperCase() === rootLanguageTooltip.service.displayText

                width: chipText.implicitWidth + 22
                height: 26
                radius: 13
                color: active ? Qt.alpha(rootLanguageTooltip.lt.tooltipAccentColor, 0.2) : "transparent"
                border.width: 1
                border.color: active ? rootLanguageTooltip.lt.tooltipAccentColor : rootLanguageTooltip.lt.tooltipTrackColor

                Text {
                    id: chipText

                    anchors.centerIn: parent
                    text: chip.modelData.toUpperCase()
                    color: chip.active ? rootLanguageTooltip.lt.tooltipAccentColor : rootLanguageTooltip.lt.tooltipDimColor
                    font.pixelSize: rootLanguageTooltip.lt.tooltipBodyPixelSize
                    font.weight: chip.active ? Font.DemiBold : Font.Normal
                }
            }
        }
    }

    Column {
        width: parent.width
        spacing: 3

        Repeater {
            model: rootLanguageTooltip.optionLines(rootLanguageTooltip.service.options)

            Text {
                required property string modelData

                width: rootLanguageTooltip.width
                text: modelData
                textFormat: Text.PlainText
                color: rootLanguageTooltip.lt.tooltipDimColor
                font.pixelSize: rootLanguageTooltip.lt.tooltipSmallPixelSize + 1
                elide: Text.ElideRight
            }
        }
    }

    Text {
        text: "Click: next layout"
        color: rootLanguageTooltip.lt.tooltipFaintColor
        font.pixelSize: rootLanguageTooltip.lt.tooltipSmallPixelSize
    }

    // "keychron-keychron-b6-pro-keyboard" -> "Keychron B6 Pro keyboard".
    function keyboardText(name) {
        const words = String(name || "").split("-").filter(word => word.length > 0);
        const kept = words.filter((word, index) => index === 0 || word !== words[index - 1]);

        return kept.map((word, index) => {
            if (/\d/.test(word) && word.length <= 4)
                return word.toUpperCase();
            if (index === kept.length - 1 && word === "keyboard")
                return word;
            return word.charAt(0).toUpperCase() + word.slice(1);
        }).join(" ");
    }

    // The xkb options in words; ones without words here are shown as they are.
    function optionLines(options) {
        const keys = {
            "alt_shift_toggle": "Alt+Shift",
            "ctrl_shift_toggle": "Ctrl+Shift",
            "win_space_toggle": "Super+Space",
            "alt_space_toggle": "Alt+Space",
            "caps_toggle": "Caps Lock",
            "rctrl": "Right Ctrl",
            "ralt": "Right Alt",
            "menu": "Menu",
            "caps": "Caps Lock",
            "lwin": "Left Super",
            "rwin": "Right Super"
        };
        const lines = [];

        for (const option of String(options || "").split(",")) {
            const parts = option.trim().split(":");

            if (parts.length !== 2)
                continue;
            if (parts[0] === "grp")
                lines.push((keys[parts[1]] || parts[1]) + " switches the layout");
            else if (parts[0] === "compose")
                lines.push((keys[parts[1]] || parts[1]) + " is Compose: é is Compose ' e");
            else
                lines.push(option.trim());
        }
        return lines;
    }
}
