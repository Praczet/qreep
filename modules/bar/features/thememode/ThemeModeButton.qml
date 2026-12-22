import QtQuick
import "../../../../components" as Components

// A moon for dark, a sun for light. Click switches, right click picks the pair.
// While the desktop replants (a switch, or wildpaper on its own schedule) the
// glyph dims and breathes, because a minute of nothing looks like a broken click.
Components.QreepModule {
    id: rootThemeModeButton

    required property QtObject service

    readonly property QtObject tokens: theme.modules.bar.thememode
    readonly property bool failed: service.error.length > 0
    readonly property bool light: service.mode === "light"

    tooltipTitle: "Theme · " + (service.busy ? "planting…" : (service.known ? service.mode : "no pair"))
    tooltipContent: tooltipText()
    tooltipStyle: failed ? "warning" : "normal"

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: ThemeModeTooltip {
        tt: rootThemeModeButton.tokens
        service: rootThemeModeButton.service
        iconFont: rootThemeModeButton.theme.iconFontFamily
    }

    onTooltipTitleChanged: refreshTooltip()
    onTooltipContentChanged: refreshTooltip()

    function refreshTooltip() {
        if (hovered)
            tooltipShowRequested(rootThemeModeButton, tooltipTitle, tooltipContent, tooltipStyle);
    }

    function tooltipText() {
        const s = service;
        const lines = [];
        if (s.profile.length > 0)
            lines.push(s.profile);
        if (s.requested.length > 0)
            lines.push("Switching to " + s.requested + ": about a minute");
        else if (s.planting)
            lines.push("Replanting the desktop");
        if (s.error.length > 0)
            lines.push(s.error);
        if (!s.known)
            lines.push("This profile has no light/dark partner.\nRight click to pick a pair.");
        else
            lines.push("Left click: switch to " + (rootThemeModeButton.light ? "dark" : "light") + "\nRight click: pick a pair");
        return lines.join("\n");
    }

    Connections {
        target: rootThemeModeButton.service

        function onPulseRequested() {
            pulseAnimation.restart();
        }
    }

    Item {
        implicitWidth: glyph.implicitWidth
        implicitHeight: glyph.implicitHeight

        Text {
            id: glyph

            anchors.centerIn: parent
            text: rootThemeModeButton.light ? rootThemeModeButton.tokens.lightIcon : rootThemeModeButton.tokens.darkIcon
            color: rootThemeModeButton.failed ? rootThemeModeButton.tokens.errorColor : (rootThemeModeButton.service.known ? rootThemeModeButton.tokens.iconColor : rootThemeModeButton.tokens.offColor)
            font.family: rootThemeModeButton.theme.iconFontFamily
            font.pixelSize: rootThemeModeButton.tokens.iconPixelSize
            transformOrigin: Item.Center

            Behavior on color {
                ColorAnimation {
                    duration: rootThemeModeButton.theme.animationFastDuration
                }
            }

            // Breathing while busy: slow enough to ignore, present enough to trust.
            SequentialAnimation on opacity {
                running: rootThemeModeButton.service.busy
                loops: Animation.Infinite
                alwaysRunToEnd: true

                NumberAnimation {
                    to: rootThemeModeButton.tokens.busyOpacity
                    duration: rootThemeModeButton.tokens.breathDuration
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    to: 1
                    duration: rootThemeModeButton.tokens.breathDuration
                    easing.type: Easing.InOutSine
                }
            }
        }
    }

    SequentialAnimation {
        id: pulseAnimation

        NumberAnimation {
            target: glyph
            property: "scale"
            from: 1
            to: rootThemeModeButton.tokens.pulseScale
            duration: rootThemeModeButton.tokens.pulseOutDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: glyph
            property: "scale"
            from: rootThemeModeButton.tokens.pulseScale
            to: 1
            duration: rootThemeModeButton.tokens.pulseInDuration
            easing.type: Easing.OutCubic
        }
    }
}
