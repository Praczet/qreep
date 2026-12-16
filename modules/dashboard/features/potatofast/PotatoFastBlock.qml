import QtQuick
import Quickshell
import Quickshell.Io
import "../../../bar/features/potatofast" as PotatoFastFeature

// POTATO fasting on the dashboard: the current fast from `potato-fast --json`
// (the same service as the bar pill) and a strip of recent fasts from POTATO's
// health.json. It reads dates and hours only; the journal notes stay where they are.
Item {
    id: rootPotatoFastBlock

    required property QtObject theme
    property var config: ({})

    readonly property QtObject dt: theme.modules.dashboard
    readonly property int historyCount: Number(config.history || 14)
    readonly property string healthPath: Quickshell.env("HOME") + "/.cache/potato/health.json"
    readonly property bool fasting: service.state === "active" || service.state === "reached-open"
    readonly property real goal: service.goalHours > 0 ? service.goalHours : fastingGoal

    property var fasts: []
    property real fastingGoal: 16
    property int weekAtGoal: 0

    clip: true

    PotatoFastFeature.PotatoFastService {
        id: service

        active: rootPotatoFastBlock.visible
        ipcEnabled: false
        Component.onCompleted: if (rootPotatoFastBlock.visible) refresh()
    }

    onVisibleChanged: if (visible) service.refresh()

    FileView {
        path: rootPotatoFastBlock.visible ? rootPotatoFastBlock.healthPath : ""
        preload: true
        watchChanges: true
        printErrors: false

        onLoaded: rootPotatoFastBlock.load(text())
        onFileChanged: reload()
    }

    function load(text) {
        try {
            const health = JSON.parse(text);
            const entries = Array.isArray(health.entries) ? health.entries : [];
            const summary = health.summary || {};

            fasts = entries.filter(entry => Number(entry.fastHours) > 0).slice(-historyCount).map(entry => ({
                        date: String(entry.date),
                        hours: Number(entry.fastHours)
                    }));
            fastingGoal = Number(summary.fastingGoalHours || 16);
            weekAtGoal = Number(summary.fasting7dSuccessDays || 0);
        } catch (problem) {
            fasts = [];
        }
    }

    function hoursText(hours) {
        const whole = Math.floor(hours);
        const minutes = Math.round((hours - whole) * 60);

        return whole + "h " + String(minutes).padStart(2, "0") + "m";
    }

    function daysAgo(dateKey) {
        const then = new Date(dateKey + "T12:00:00");
        const days = Math.round((Date.now() - then.getTime()) / 86400000);

        return days <= 0 ? "today" : days === 1 ? "yesterday" : days + " days ago";
    }

    readonly property var lastFast: fasts.length > 0 ? fasts[fasts.length - 1] : null
    readonly property real strongest: fasts.reduce((most, fast) => Math.max(most, fast.hours), goal)

    Column {
        anchors.fill: parent
        spacing: 10

        Row {
            width: parent.width

            Text {
                width: parent.width / 2
                text: "POTATO fast"
                color: rootPotatoFastBlock.dt.primaryTextColor
                font.pixelSize: 18
                font.bold: true
            }

            Text {
                width: parent.width / 2
                horizontalAlignment: Text.AlignRight
                text: "goal " + rootPotatoFastBlock.goal + "h"
                color: rootPotatoFastBlock.dt.secondaryTextColor
                font.pixelSize: rootPotatoFastBlock.dt.metaPixelSize
            }
        }

        Row {
            spacing: 20

            // The current fast as a ring; an empty ring when there is none.
            Canvas {
                id: ring

                readonly property real progress: rootPotatoFastBlock.fasting ? Math.min(1, service.percentage / 100) : 0
                readonly property color trackColor: Qt.rgba(rootPotatoFastBlock.dt.borderColor.r, rootPotatoFastBlock.dt.borderColor.g, rootPotatoFastBlock.dt.borderColor.b, 0.35)
                readonly property color fillColor: service.success ? rootPotatoFastBlock.dt.accentColor : rootPotatoFastBlock.dt.primaryTextColor

                width: 120
                height: 120
                onProgressChanged: requestPaint()
                onFillColorChanged: requestPaint()

                onPaint: {
                    const context = getContext("2d");
                    const center = width / 2;
                    const radius = center - 8;

                    context.reset();
                    context.lineWidth = 10;
                    context.lineCap = "round";
                    context.strokeStyle = trackColor;
                    context.beginPath();
                    context.arc(center, center, radius, 0, Math.PI * 2);
                    context.stroke();

                    if (progress > 0) {
                        context.strokeStyle = fillColor;
                        context.beginPath();
                        context.arc(center, center, radius, -Math.PI / 2, -Math.PI / 2 + progress * Math.PI * 2);
                        context.stroke();
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: rootPotatoFastBlock.fasting ? service.percentage + "%" : "—"
                    color: rootPotatoFastBlock.dt.primaryTextColor
                    font.pixelSize: 24
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: rootPotatoFastBlock.width - ring.width - 20
                spacing: 4

                Text {
                    width: parent.width
                    text: rootPotatoFastBlock.fasting ? service.timeText : "Not fasting"
                    color: rootPotatoFastBlock.dt.primaryTextColor
                    font.pixelSize: 26
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: text.length > 0
                    text: rootPotatoFastBlock.fasting && service.remainingText.length > 0 ? service.remainingText + " to go" : rootPotatoFastBlock.fasting ? "goal reached" : ""
                    color: rootPotatoFastBlock.dt.accentColor
                    font.pixelSize: rootPotatoFastBlock.dt.bodyPixelSize
                }

                Text {
                    width: parent.width
                    text: rootPotatoFastBlock.lastFast ? "Last fast " + rootPotatoFastBlock.hoursText(rootPotatoFastBlock.lastFast.hours) + ", " + rootPotatoFastBlock.daysAgo(rootPotatoFastBlock.lastFast.date) : "No fasts recorded yet."
                    color: rootPotatoFastBlock.dt.secondaryTextColor
                    font.pixelSize: rootPotatoFastBlock.dt.bodyPixelSize
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: rootPotatoFastBlock.weekAtGoal + " / 7 days at goal this week"
                    color: rootPotatoFastBlock.dt.secondaryTextColor
                    font.pixelSize: rootPotatoFastBlock.dt.metaPixelSize
                }
            }
        }

        // Recent fasts: one bar each, the goal as a dashed line. Bars at goal use the accent.
        Item {
            id: strip

            visible: rootPotatoFastBlock.fasts.length > 0
            width: parent.width
            height: Math.max(40, rootPotatoFastBlock.height - y)

            readonly property real barGap: 6
            readonly property real barWidth: (width - barGap * (rootPotatoFastBlock.historyCount - 1)) / rootPotatoFastBlock.historyCount
            readonly property real chartHeight: height - 16

            Rectangle {
                x: 0
                width: parent.width
                height: 1
                y: strip.chartHeight * (1 - rootPotatoFastBlock.goal / rootPotatoFastBlock.strongest)
                color: rootPotatoFastBlock.dt.secondaryTextColor
                opacity: 0.45
            }

            Repeater {
                model: rootPotatoFastBlock.fasts

                Rectangle {
                    required property var modelData
                    required property int index

                    x: (rootPotatoFastBlock.historyCount - rootPotatoFastBlock.fasts.length + index) * (strip.barWidth + strip.barGap)
                    width: strip.barWidth
                    height: Math.max(3, strip.chartHeight * modelData.hours / rootPotatoFastBlock.strongest)
                    y: strip.chartHeight - height
                    radius: 3
                    color: modelData.hours >= rootPotatoFastBlock.goal ? rootPotatoFastBlock.dt.accentColor : rootPotatoFastBlock.dt.secondaryTextColor
                    opacity: modelData.hours >= rootPotatoFastBlock.goal ? 0.9 : 0.5
                }
            }

            Text {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                text: rootPotatoFastBlock.fasts.length > 0 ? rootPotatoFastBlock.fasts[0].date.slice(5) : ""
                color: rootPotatoFastBlock.dt.secondaryTextColor
                font.pixelSize: 10
            }

            Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                text: rootPotatoFastBlock.lastFast ? rootPotatoFastBlock.lastFast.date.slice(5) : ""
                color: rootPotatoFastBlock.dt.secondaryTextColor
                font.pixelSize: 10
            }
        }
    }
}
