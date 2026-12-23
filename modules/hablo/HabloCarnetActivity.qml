import QtQuick

// The Carnet's first page: how much you have played, from the attempts log. A
// GitHub-style grid of answers per day, weeks as columns, Monday on top, plus the
// streak. Nothing here is a score; it is only what happened.
Item {
    id: rootHabloCarnetActivity

    required property QtObject st
    required property QtObject service
    required property string interfaceLanguage

    readonly property var days: service.playedDays
    readonly property var dayKeys: Object.keys(days)
    readonly property int totalAnswers: dayKeys.reduce((sum, key) => sum + days[key], 0)
    readonly property int bestStreak: service.longestStreak(days)
    readonly property var locale: Qt.locale(interfaceLanguage === "fr" ? "fr_FR" : "en_GB")
    // As many weeks as fit the card, never more than a year.
    readonly property int weeks: Math.max(1, Math.min(st.activityMaxWeeks, Math.floor((gridArea.width - st.activityDayLabelWidth) / (st.activityCell + st.activityGap))))
    readonly property date today: new Date()
    // Monday of the first week shown.
    readonly property date firstMonday: {
        const start = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        const sinceMonday = (start.getDay() + 6) % 7;

        start.setDate(start.getDate() - sinceMonday - (weeks - 1) * 7);
        return start;
    }
    readonly property int answersShown: {
        let sum = 0;

        for (let offset = 0; offset < weeks * 7; offset++)
            sum += days[service.dayKey(dayAt(offset).getTime())] || 0;

        return sum;
    }
    property string hovered: ""

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    function dayAt(offset) {
        const day = new Date(firstMonday);

        day.setDate(day.getDate() + offset);
        return day;
    }

    // 0 for nothing, then 1-4 by fixed thresholds: a quiet day should look quiet
    // even after a busy one.
    function levelOf(count) {
        const steps = st.activityThresholds;
        let level = 0;

        for (let index = 0; index < steps.length; index++)
            if (count >= steps[index])
                level = index + 1;

        return level;
    }

    function cellColor(level) {
        if (level === 0)
            return st.activityEmptyColor;

        const accent = st.accentColor;

        return Qt.rgba(accent.r, accent.g, accent.b, st.activityOpacities[level - 1]);
    }

    function describe(day) {
        const count = days[service.dayKey(day.getTime())] || 0;

        return t("activityDay").replace("%1", day.toLocaleDateString(locale, "dddd d MMMM")).replace("%2", count);
    }

    component StatTile: Column {
        required property string value
        required property string label

        width: (parent.width - rootHabloCarnetActivity.st.sectionSpacing * 3) / 4
        spacing: 2

        Text {
            width: parent.width
            text: parent.value
            color: rootHabloCarnetActivity.st.primaryTextColor
            font.pixelSize: rootHabloCarnetActivity.st.activityStatPixelSize
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            width: parent.width
            text: parent.label
            color: rootHabloCarnetActivity.st.secondaryTextColor
            font.pixelSize: rootHabloCarnetActivity.st.headerPixelSize
            horizontalAlignment: Text.AlignHCenter
        }
    }

    Column {
        anchors.fill: parent
        spacing: rootHabloCarnetActivity.st.sectionSpacing

        HabloCard {
            width: parent.width
            st: rootHabloCarnetActivity.st

            Row {
                width: parent.width
                spacing: rootHabloCarnetActivity.st.sectionSpacing

                StatTile {
                    value: "🔥 " + rootHabloCarnetActivity.service.streak
                    label: rootHabloCarnetActivity.t("streakNow")
                }

                StatTile {
                    value: String(rootHabloCarnetActivity.bestStreak)
                    label: rootHabloCarnetActivity.t("streakBest")
                }

                StatTile {
                    value: String(rootHabloCarnetActivity.dayKeys.length)
                    label: rootHabloCarnetActivity.t("daysPlayed")
                }

                StatTile {
                    value: String(rootHabloCarnetActivity.totalAnswers)
                    label: rootHabloCarnetActivity.t("answers")
                }
            }
        }

        HabloCard {
            width: parent.width
            st: rootHabloCarnetActivity.st

            Item {
                width: parent.width
                height: activityTitle.implicitHeight

                Text {
                    id: activityTitle

                    anchors.left: parent.left
                    text: rootHabloCarnetActivity.t("answersIn").replace("%1", rootHabloCarnetActivity.answersShown).replace("%2", rootHabloCarnetActivity.weeks)
                    color: rootHabloCarnetActivity.st.secondaryTextColor
                    font.pixelSize: rootHabloCarnetActivity.st.headerPixelSize
                    font.bold: true
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: rootHabloCarnetActivity.st.activityGap

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        rightPadding: rootHabloCarnetActivity.st.activityGap
                        text: rootHabloCarnetActivity.t("less")
                        color: rootHabloCarnetActivity.st.secondaryTextColor
                        font.pixelSize: rootHabloCarnetActivity.st.hintPixelSize
                    }

                    Repeater {
                        model: rootHabloCarnetActivity.st.activityThresholds.length + 1

                        Rectangle {
                            required property int index

                            anchors.verticalCenter: parent.verticalCenter
                            width: rootHabloCarnetActivity.st.activityCell
                            height: rootHabloCarnetActivity.st.activityCell
                            radius: rootHabloCarnetActivity.st.activityCellRadius
                            color: rootHabloCarnetActivity.cellColor(index)
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        leftPadding: rootHabloCarnetActivity.st.activityGap
                        text: rootHabloCarnetActivity.t("more")
                        color: rootHabloCarnetActivity.st.secondaryTextColor
                        font.pixelSize: rootHabloCarnetActivity.st.hintPixelSize
                    }
                }
            }

            Item {
                id: gridArea

                readonly property real step: rootHabloCarnetActivity.st.activityCell + rootHabloCarnetActivity.st.activityGap

                width: parent.width
                height: rootHabloCarnetActivity.st.activityMonthHeight + step * 7

                // A month's name over the first week that starts in it.
                Repeater {
                    model: rootHabloCarnetActivity.weeks

                    Text {
                        required property int index
                        readonly property date monday: rootHabloCarnetActivity.dayAt(index * 7)
                        readonly property bool firstOfMonth: index === 0 || rootHabloCarnetActivity.dayAt((index - 1) * 7).getMonth() !== monday.getMonth()

                        // The first week belongs to a month that is nearly over: no room for its name.
                        visible: firstOfMonth && index < rootHabloCarnetActivity.weeks - 1 && !(index === 0 && rootHabloCarnetActivity.dayAt(14).getMonth() !== monday.getMonth())
                        x: rootHabloCarnetActivity.st.activityDayLabelWidth + index * gridArea.step
                        text: monday.toLocaleDateString(rootHabloCarnetActivity.locale, "MMM")
                        color: rootHabloCarnetActivity.st.secondaryTextColor
                        font.pixelSize: rootHabloCarnetActivity.st.hintPixelSize
                    }
                }

                // Monday, Wednesday, Friday, like everyone else does it.
                Repeater {
                    model: [0, 2, 4]

                    Text {
                        required property int modelData

                        y: rootHabloCarnetActivity.st.activityMonthHeight + modelData * gridArea.step
                        height: rootHabloCarnetActivity.st.activityCell
                        verticalAlignment: Text.AlignVCenter
                        text: rootHabloCarnetActivity.dayAt(modelData).toLocaleDateString(rootHabloCarnetActivity.locale, "ddd")
                        color: rootHabloCarnetActivity.st.secondaryTextColor
                        font.pixelSize: rootHabloCarnetActivity.st.hintPixelSize
                    }
                }

                Repeater {
                    model: rootHabloCarnetActivity.weeks * 7

                    Rectangle {
                        id: dayCell

                        required property int index
                        readonly property date day: rootHabloCarnetActivity.dayAt(index)
                        readonly property bool future: day > rootHabloCarnetActivity.today
                        readonly property int count: rootHabloCarnetActivity.days[rootHabloCarnetActivity.service.dayKey(day.getTime())] || 0
                        readonly property bool isToday: rootHabloCarnetActivity.service.dayKey(day.getTime()) === rootHabloCarnetActivity.service.dayKey(rootHabloCarnetActivity.today.getTime())

                        visible: !future
                        x: rootHabloCarnetActivity.st.activityDayLabelWidth + Math.floor(index / 7) * gridArea.step
                        y: rootHabloCarnetActivity.st.activityMonthHeight + (index % 7) * gridArea.step
                        width: rootHabloCarnetActivity.st.activityCell
                        height: rootHabloCarnetActivity.st.activityCell
                        radius: rootHabloCarnetActivity.st.activityCellRadius
                        color: rootHabloCarnetActivity.cellColor(rootHabloCarnetActivity.levelOf(count))
                        border.width: isToday || cellHover.hovered ? 1 : 0
                        border.color: rootHabloCarnetActivity.st.primaryTextColor

                        HoverHandler {
                            id: cellHover

                            onHoveredChanged: rootHabloCarnetActivity.hovered = hovered ? rootHabloCarnetActivity.describe(dayCell.day) : ""
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: rootHabloCarnetActivity.hovered.length > 0 ? rootHabloCarnetActivity.hovered : rootHabloCarnetActivity.describe(rootHabloCarnetActivity.today)
                color: rootHabloCarnetActivity.hovered.length > 0 ? rootHabloCarnetActivity.st.primaryTextColor : rootHabloCarnetActivity.st.secondaryTextColor
                font.pixelSize: rootHabloCarnetActivity.st.headerPixelSize
            }
        }
    }
}
