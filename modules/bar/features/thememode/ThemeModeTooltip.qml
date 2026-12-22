import QtQuick

// The theme pill's hover card: the pair as two tiles, dark and light, the one in use
// lit; while the desktop replants, the target tile breathes. Bound to the service, so
// a click under the pointer shows the switch as it happens.
Column {
    id: rootThemeModeTooltip

    required property QtObject tt
    required property QtObject service
    required property string iconFont

    readonly property bool light: service.mode === "light"
    readonly property string darkProfile: light ? service.counterpart : service.profile
    readonly property string lightProfile: light ? service.profile : service.counterpart
    readonly property string family: service.known && service.counterpart.length > 0 ? service.pairLabel(darkProfile, lightProfile) : ""

    spacing: 12
    width: tt.tooltipWidth

    Column {
        width: parent.width
        spacing: 3

        Text {
            text: rootThemeModeTooltip.service.busy ? "Replanting…" : rootThemeModeTooltip.service.known ? (rootThemeModeTooltip.light ? "Light" : "Dark") : "No pair"
            color: rootThemeModeTooltip.service.known ? rootThemeModeTooltip.tt.tooltipTextColor : rootThemeModeTooltip.tt.tooltipDimColor
            font.pixelSize: rootThemeModeTooltip.tt.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            width: parent.width
            text: rootThemeModeTooltip.subline()
            textFormat: Text.PlainText
            color: rootThemeModeTooltip.service.error.length > 0 ? rootThemeModeTooltip.tt.errorColor : rootThemeModeTooltip.tt.tooltipDimColor
            font.pixelSize: rootThemeModeTooltip.tt.tooltipBodyPixelSize
            wrapMode: Text.Wrap
        }
    }

    // The pair, side by side.
    Row {
        visible: rootThemeModeTooltip.service.known && rootThemeModeTooltip.service.counterpart.length > 0
        spacing: 10

        Repeater {
            model: [
                { "mode": "dark", "icon": rootThemeModeTooltip.tt.darkIcon, "profile": rootThemeModeTooltip.darkProfile },
                { "mode": "light", "icon": rootThemeModeTooltip.tt.lightIcon, "profile": rootThemeModeTooltip.lightProfile }
            ]

            Rectangle {
                id: tile

                required property var modelData

                readonly property bool current: rootThemeModeTooltip.service.mode === modelData.mode
                readonly property bool target: rootThemeModeTooltip.service.requested === modelData.mode

                width: (rootThemeModeTooltip.width - 10) / 2
                height: 58
                radius: 14
                color: current ? Qt.alpha(rootThemeModeTooltip.tt.popupAccentColor, 0.18) : "transparent"
                border.width: 1
                border.color: current || target ? rootThemeModeTooltip.tt.popupAccentColor : rootThemeModeTooltip.tt.tooltipTrackColor

                SequentialAnimation on opacity {
                    running: tile.target
                    loops: Animation.Infinite
                    alwaysRunToEnd: true

                    NumberAnimation {
                        to: 0.45
                        duration: rootThemeModeTooltip.tt.breathDuration
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 1
                        duration: rootThemeModeTooltip.tt.breathDuration
                        easing.type: Easing.InOutSine
                    }
                }

                Text {
                    id: tileIcon

                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: tile.modelData.icon
                    color: tile.current ? rootThemeModeTooltip.tt.popupAccentColor : rootThemeModeTooltip.tt.tooltipDimColor
                    font.family: rootThemeModeTooltip.iconFont
                    font.pixelSize: 20
                }

                Column {
                    anchors.left: tileIcon.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: tile.modelData.mode
                        color: tile.current ? rootThemeModeTooltip.tt.tooltipTextColor : rootThemeModeTooltip.tt.tooltipDimColor
                        font.pixelSize: rootThemeModeTooltip.tt.tooltipBodyPixelSize
                        font.weight: tile.current ? Font.DemiBold : Font.Normal
                    }

                    Text {
                        width: parent.width
                        text: rootThemeModeTooltip.shortName(tile.modelData.profile)
                        textFormat: Text.PlainText
                        color: rootThemeModeTooltip.tt.tooltipFaintColor
                        font.pixelSize: rootThemeModeTooltip.tt.tooltipSmallPixelSize
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    Text {
        width: parent.width
        text: rootThemeModeTooltip.service.known ? "Click: switch to " + (rootThemeModeTooltip.light ? "dark" : "light") + "  ·  Right-click: pick a pair" : "Right-click: pick a pair"
        color: rootThemeModeTooltip.tt.tooltipFaintColor
        font.pixelSize: rootThemeModeTooltip.tt.tooltipSmallPixelSize
    }

    // "desktop-nord-tweak-dark-ripening" in the "ripening" family -> "nord tweak".
    function shortName(profile) {
        let name = String(profile || "").replace(/^desktop-/, "");

        if (family.length > 0)
            name = name.replace(new RegExp("-" + family + "$"), "");
        return name.replace(/-(dark|light)$/, "").replace(/-/g, " ");
    }

    function subline() {
        if (service.error.length > 0)
            return service.error;
        if (service.requested.length > 0)
            return "switching to " + service.requested + ": about a minute";
        if (service.planting)
            return "wildpaper is replanting the desktop";
        if (!service.known)
            return "this profile has no light or dark partner";
        return family.length > 0 ? "the " + family.replace(/-/g, " ") + " pair" : shortName(service.profile);
    }
}
