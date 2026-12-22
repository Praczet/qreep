import QtQuick
import QtQuick.Effects
import "../../../../components" as Components

Components.QreepModule {
    id: rootWayvibesButton

    required property QtObject service

    readonly property QtObject tokens: theme.modules.bar.wayvibes
    readonly property bool failed: service.error.length > 0
    readonly property color statusColor: failed ? tokens.errorColor : (service.running ? tokens.onColor : tokens.offColor)

    tooltipTitle: "Wayvibes · " + (service.busy ? (service.pendingAction === "start" ? "starting…" : "stopping…") : (service.running ? "on" : "off"))
    tooltipContent: tooltipHtml()
    tooltipStyle: failed ? "warning" : "normal"

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: WayvibesTooltip {
        wt: rootWayvibesButton.tokens
        service: rootWayvibesButton.service
    }

    // The shared tooltip copies its text on hover. Clicking changes the state
    // under the pointer, so hand it the new text instead of a stale "on".
    onTooltipTitleChanged: refreshTooltip()
    onTooltipContentChanged: refreshTooltip()

    function refreshTooltip() {
        if (hovered)
            tooltipShowRequested(rootWayvibesButton, tooltipTitle, tooltipContent, tooltipStyle);
    }

    function pulse() {
        pulseAnimation.restart();
    }

    function hex(value) {
        return String(value).length === 9 ? "#" + String(value).slice(3) : String(value);
    }

    // The shared tooltip is StyledText: <br>, <b> and <font> work, tables and
    // <p> do not (they collapse into one long line). Keep to those three.
    function colored(text, color) {
        return "<font color=\"" + hex(color) + "\">" + text + "</font>";
    }

    function row(label, value, valueColor) {
        return colored(label, tokens.tooltipLabelColor) + "&nbsp;&nbsp;" + colored("<b>" + value + "</b>", valueColor);
    }

    function stateText(isRunning, pid) {
        return isRunning ? "● on" + colored("&nbsp;&nbsp;pid " + pid, tokens.tooltipLabelColor) : "○ off";
    }

    function tooltipHtml() {
        const s = service;
        const lines = [];

        lines.push(row("Profile", escapeHtml(s.profile), s.profile === "none" ? tokens.tooltipOffColor : tokens.tooltipValueColor));
        lines.push(row("Keyboard", stateText(s.keyboardRunning, s.keyboardPid), s.keyboardRunning ? tokens.tooltipOnColor : tokens.tooltipOffColor));
        lines.push(row("Device", s.keyboardDevice.length > 0 ? escapeHtml(s.keyboardDevice) : "not found", tokens.tooltipValueColor));
        lines.push(row("Mouse", stateText(s.mouseRunning, s.mousePid), s.mouseRunning ? tokens.tooltipOnColor : tokens.tooltipOffColor));

        if (s.error.length > 0)
            lines.push(colored(escapeHtml(s.error), tokens.errorColor));

        lines.push("");
        lines.push(colored("Click turns clicking " + (s.running ? "off" : "on") + "<br>Right click for volume", tokens.tooltipLabelColor));
        return lines.join("<br>");
    }

    function escapeHtml(text) {
        return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    Connections {
        target: rootWayvibesButton.service

        function onPulseRequested() {
            rootWayvibesButton.pulse();
        }
    }

    Item {
        id: wayvibesIconWrapper

        width: rootWayvibesButton.tokens.iconWidth
        height: rootWayvibesButton.tokens.iconPixelSize
        opacity: rootWayvibesButton.service.busy ? rootWayvibesButton.tokens.busyOpacity : (rootWayvibesButton.service.running || rootWayvibesButton.failed ? 1 : rootWayvibesButton.tokens.offOpacity)
        transformOrigin: Item.Center

        Behavior on opacity {
            NumberAnimation {
                duration: rootWayvibesButton.theme.animationFastDuration
                easing.type: Easing.OutCubic
            }
        }

        // The SVG is white; colorization 1 turns white into statusColor, so
        // the icon follows Bloom without a second copy per colour.
        Image {
            id: wayvibesIcon

            anchors.fill: parent
            source: rootWayvibesButton.service.running ? rootWayvibesButton.tokens.onIcon : rootWayvibesButton.tokens.offIcon
            sourceSize.width: width * 2
            sourceSize.height: height * 2
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            source: wayvibesIcon
            colorization: 1
            colorizationColor: rootWayvibesButton.statusColor
        }
    }

    SequentialAnimation {
        id: pulseAnimation

        NumberAnimation {
            target: wayvibesIconWrapper
            property: "scale"
            from: 1
            to: rootWayvibesButton.tokens.pulseScale
            duration: rootWayvibesButton.tokens.pulseOutDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: wayvibesIconWrapper
            property: "scale"
            from: rootWayvibesButton.tokens.pulseScale
            to: 1
            duration: rootWayvibesButton.tokens.pulseInDuration
            easing.type: Easing.OutCubic
        }
    }
}
