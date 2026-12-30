import QtQuick
import QtQuick.Shapes
import Quickshell

// The pill's tooltip: the profile's name, why it was chosen, and a small map of the
// screens drawn to scale where they really are. An output the profile turned off
// (the laptop panel with the lid closed) is a dashed outline beside them.
Column {
    id: rootMonitorProfileTooltip

    required property QtObject mt
    required property QtObject service

    readonly property var profile: service.monitorProfile
    // "DP-7 on; eDP-1 off; lid closed": the on/off parts go on the map, the rest is said.
    readonly property var detailParts: String(profile ? profile.detail || "" : "").split(";").map(part => part.trim()).filter(part => part.length > 0)
    readonly property var offOutputs: detailParts.filter(part => / off$/.test(part)).map(part => part.replace(/ off$/, ""))
    readonly property string remark: detailParts.filter(part => !/ (on|off)$/.test(part)).join(" · ")
    readonly property var screens: Quickshell.screens.filter(screen => screen.width > 0).slice().sort((left, right) => left.x - right.x || left.y - right.y)

    // The map, scaled to fit.
    readonly property real mapLeft: screens.length > 0 ? Math.min(...screens.map(screen => screen.x)) : 0
    readonly property real mapTop: screens.length > 0 ? Math.min(...screens.map(screen => screen.y)) : 0
    readonly property real spanWidth: Math.max(1, Math.max(...screens.map(screen => screen.x + screen.width)) - mapLeft)
    readonly property real spanHeight: Math.max(1, Math.max(...screens.map(screen => screen.y + screen.height)) - mapTop)
    readonly property real ghostRoom: offOutputs.length > 0 ? mt.tooltipGhostWidth + mt.tooltipMapGap : 0
    readonly property real mapScale: Math.min((mt.tooltipMapWidth - ghostRoom) / spanWidth, mt.tooltipMapHeight / spanHeight)

    spacing: 12
    topPadding: 2
    bottomPadding: 2

    Column {
        spacing: 2

        Text {
            text: rootMonitorProfileTooltip.profile ? String(rootMonitorProfileTooltip.profile.profile || "unknown") : "no profile"
            textFormat: Text.PlainText
            color: rootMonitorProfileTooltip.mt.accentColor
            font.pixelSize: rootMonitorProfileTooltip.mt.tooltipNamePixelSize
            font.weight: Font.Light
        }

        Text {
            text: rootMonitorProfileTooltip.profile ? [rootMonitorProfileTooltip.remark, rootMonitorProfileTooltip.reasonText()].filter(part => part.length > 0).join(" · ") : "Nothing in " + rootMonitorProfileTooltip.service.profilePath + " yet."
            textFormat: Text.PlainText
            color: rootMonitorProfileTooltip.mt.dimColor
            font.pixelSize: rootMonitorProfileTooltip.mt.tooltipSmallPixelSize
        }
    }

    // --- the map ---------------------------------------------------------------------
    Item {
        visible: rootMonitorProfileTooltip.screens.length > 0
        width: rootMonitorProfileTooltip.spanWidth * rootMonitorProfileTooltip.mapScale + rootMonitorProfileTooltip.ghostRoom
        height: rootMonitorProfileTooltip.spanHeight * rootMonitorProfileTooltip.mapScale

        Repeater {
            model: rootMonitorProfileTooltip.screens

            Rectangle {
                id: screenBox

                required property var modelData

                readonly property var entry: rootMonitorProfileTooltip.entryFor(modelData.name)

                x: (modelData.x - rootMonitorProfileTooltip.mapLeft) * rootMonitorProfileTooltip.mapScale
                y: (modelData.y - rootMonitorProfileTooltip.mapTop) * rootMonitorProfileTooltip.mapScale
                width: modelData.width * rootMonitorProfileTooltip.mapScale - 3
                height: modelData.height * rootMonitorProfileTooltip.mapScale - 3
                radius: 7
                color: Qt.alpha(rootMonitorProfileTooltip.mt.accentColor, 0.14)
                border.width: 1.5
                border.color: Qt.alpha(rootMonitorProfileTooltip.mt.accentColor, 0.8)

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 12
                    spacing: 1

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: screenBox.modelData.name
                        color: rootMonitorProfileTooltip.mt.textColor
                        font.pixelSize: rootMonitorProfileTooltip.mt.tooltipBodyPixelSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: parent.parent.height > 40
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: screenBox.modelData.width + " × " + screenBox.modelData.height
                        color: rootMonitorProfileTooltip.mt.dimColor
                        font.pixelSize: rootMonitorProfileTooltip.mt.tooltipSmallPixelSize
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // Outputs the profile turned off: a dashed outline, bottom-right of the rest.
        Repeater {
            model: rootMonitorProfileTooltip.offOutputs

            Item {
                id: ghost

                required property string modelData
                required property int index

                x: rootMonitorProfileTooltip.spanWidth * rootMonitorProfileTooltip.mapScale + rootMonitorProfileTooltip.mt.tooltipMapGap
                y: parent.height - height - index * (height + 4)
                width: rootMonitorProfileTooltip.mt.tooltipGhostWidth
                height: Math.round(width * 0.625)

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeColor: rootMonitorProfileTooltip.mt.faintColor
                        strokeWidth: 1.5
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [3, 3]
                        fillColor: "transparent"

                        PathRectangle {
                            x: 1
                            y: 1
                            width: ghost.width - 2
                            height: ghost.height - 2
                            radius: 6
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ghost.modelData
                        color: rootMonitorProfileTooltip.mt.dimColor
                        font.pixelSize: rootMonitorProfileTooltip.mt.tooltipSmallPixelSize
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "off"
                        color: rootMonitorProfileTooltip.mt.dimColor
                        font.pixelSize: rootMonitorProfileTooltip.mt.tooltipSmallPixelSize
                    }
                }
            }
        }
    }

    // --- one line per screen ---------------------------------------------------------
    Column {
        spacing: 3

        Repeater {
            model: rootMonitorProfileTooltip.screens

            Row {
                id: line

                required property var modelData

                readonly property var entry: rootMonitorProfileTooltip.entryFor(modelData.name)

                spacing: 8

                Text {
                    text: line.entry && line.entry.display && line.entry.display.label ? line.entry.display.label : line.modelData.model || line.modelData.name
                    textFormat: Text.PlainText
                    color: rootMonitorProfileTooltip.mt.textColor
                    font.pixelSize: rootMonitorProfileTooltip.mt.tooltipBodyPixelSize
                }

                Text {
                    text: rootMonitorProfileTooltip.facts(line.modelData, line.entry)
                    textFormat: Text.PlainText
                    color: rootMonitorProfileTooltip.mt.dimColor
                    font.pixelSize: rootMonitorProfileTooltip.mt.tooltipSmallPixelSize
                    anchors.baseline: parent.children[0].baseline
                }
            }
        }
    }

    Text {
        text: "Click: arrange the screens  ·  Right-click: pick a profile"
        color: rootMonitorProfileTooltip.mt.faintColor
        font.pixelSize: rootMonitorProfileTooltip.mt.tooltipSmallPixelSize
    }

    function entryFor(name) {
        const layout = profile && Array.isArray(profile.layout) ? profile.layout : [];

        return layout.find(entry => entry && entry.display_name === name) || null;
    }

    // Only what is not the default: "scale 1" and "preferred" say nothing.
    function facts(screen, entry) {
        const parts = [screen.name];
        const display = entry && entry.display ? entry.display : {};

        if (display.mode && display.mode !== "preferred")
            parts.push(display.mode);
        if (display.scale && Number(display.scale) !== 1)
            parts.push("scale " + display.scale);
        return parts.join(" · ");
    }

    function reasonText() {
        const reason = String(profile ? profile.reason || "" : "");
        // The reasons monitors.lua passes to apply() / apply_soon().
        const known = {
            "config-load": "set when Hyprland loaded its config",
            "monitor-added": "set when a screen was plugged in",
            "monitor-removed": "set when a screen was unplugged",
            "lid-switch": "set when the lid opened or closed"
        };

        return known[reason] || (reason.length > 0 ? "reason: " + reason.replace(/-/g, " ") : "");
    }
}
