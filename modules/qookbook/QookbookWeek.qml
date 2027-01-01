import QtQuick
import "../places"
import "QookbookMeals.js" as Meals

// One week of meals: seven days, and breakfast, lunch and dinner for each. It only draws; QookbookBody has the keys.
Item {
    id: rootQookbookWeek

    required property QtObject st
    property var meals: []
    property var recipes: []
    // Days as numbers, see QookbookMeals.js.
    property int start: 0
    property int today: 0
    // The place you are at, { day, meal }, or null. Two lines lead to it.
    property var guide: null
    // Which one, when there are more dishes for that meal.
    property int dishAt: 0
    // What would stand there next, { title }, or null.
    property var hand: null
    // The planned meal that is on its way to another place, by its key.
    property string leaving: ""
    // The days you buy for, { first, last } from 0 to 6, or null.
    property var period: null
    // The keys that lead here, while Alt is held.
    property bool showKeys: false
    // The meal you are asked about, "How was it?", or null. Then the keyboard is in the line for the answer.
    property var about: null
    property int stars: 0
    // Why the last change did not happen.
    property string complaint: ""
    readonly property bool alternates: !isNaN(Meals.number(st.myWeek))
    readonly property bool isMine: Meals.isMine(start, st.myWeek, st.weekStart)
    readonly property int count: meals.filter(meal => Meals.number(meal.day) >= start && Meals.number(meal.day) < start + 7).length
    readonly property int labelWidth: 84
    readonly property real dayWidth: (width - labelWidth) / 7
    readonly property int rowsY: 64
    readonly property int rowHeight: Math.floor((height - rowsY) / 3)
    readonly property int discSize: rowHeight - 10

    signal picked(int day, int meal, int dish)
    signal listRequested
    // The mouse takes a planned meal along; x and y are in here.
    signal lifted(var meal)
    signal dragged(real x, real y)
    signal dropped(bool done)
    signal answered(int stars, string note)
    signal dismissed

    onAboutChanged: {
        if (!about)
            return;
        stars = about.stars;
        line.text = about.note;
        line.forceActiveFocus();
    }

    component Small: Text {
        color: rootQookbookWeek.st.dimColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 15
    }

    // Under the mouse: { day, meal, dish }, or null beside the days.
    function hit(x, y): var {
        const day = Math.floor((x - labelWidth) / dayWidth);
        const meal = Math.floor((y - rowsY) / rowHeight);

        if (day < 0 || day > 6 || meal < 0 || meal > 2)
            return null;
        const many = Math.min(3, Meals.at(meals, start + day, meal).length);
        const beside = x - labelWidth - day * dayWidth - (dayWidth - 4) / 2;

        return { day: day, meal: meal, dish: Math.max(0, Math.min(many - 1, Math.round(beside / 20 + (many - 1) / 2))) };
    }

    function coverOf(title): string {
        const recipe = recipes.find(one => !one.draft && one.title === title);

        return recipe ? recipe.cover : "";
    }

    Row {
        id: heading

        spacing: 14
        visible: rootQookbookWeek.complaint.length === 0 && !question.visible

        Text {
            color: rootQookbookWeek.isMine ? rootQookbookWeek.st.textColor : rootQookbookWeek.st.dimColor
            font.family: rootQookbookWeek.st.capsFamily
            font.pixelSize: 24
            font.letterSpacing: 1
            text: !rootQookbookWeek.alternates ? "MEALS" : rootQookbookWeek.isMine ? "YOUR WEEK" : "NOT YOUR WEEK"
        }
        Small {
            y: 5
            text: Meals.away(rootQookbookWeek.start, rootQookbookWeek.today, rootQookbookWeek.st.weekStart) + "  ·  " + Meals.span(rootQookbookWeek.start, rootQookbookWeek.today)
                + (rootQookbookWeek.count > 0 ? "  ·  " + rootQookbookWeek.count + (rootQookbookWeek.count === 1 ? " meal" : " meals") : "")
        }
    }
    Row {
        id: question

        spacing: 16
        visible: rootQookbookWeek.about !== null && rootQookbookWeek.complaint.length === 0

        Text {
            id: asked

            width: Math.min(implicitWidth, rootQookbookWeek.width * 0.42)
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: rootQookbookWeek.st.textColor
            font.family: rootQookbookWeek.st.capsFamily
            font.pixelSize: 24
            font.letterSpacing: 1
            text: rootQookbookWeek.about ? "HOW WAS " + rootQookbookWeek.about.title.toUpperCase() + "?" : ""
        }
        Row {
            id: rating

            y: 2

            Repeater {
                model: 5

                Text {
                    required property int index

                    color: index < rootQookbookWeek.stars ? rootQookbookWeek.st.accentColor : rootQookbookWeek.st.faintColor
                    font.pixelSize: 19
                    text: index < rootQookbookWeek.stars ? "★" : "☆"

                    MouseArea {
                        anchors.fill: parent
                        onClicked: rootQookbookWeek.stars = parent.index + 1
                    }
                }
            }
        }
        Item {
            width: rootQookbookWeek.width - asked.width - rating.width - question.spacing * 2
            height: 28

            TextInput {
                id: line

                objectName: "line"
                width: parent.width
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                maximumLength: 200
                color: rootQookbookWeek.st.textColor
                selectionColor: Qt.alpha(rootQookbookWeek.st.accentColor, 0.3)
                font.family: rootQookbookWeek.st.machineFamily
                font.pixelSize: 18

                // Every key stays here, or the page would take it for one of its own.
                Keys.onPressed: event => {
                    event.accepted = true;
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                        rootQookbookWeek.answered(rootQookbookWeek.stars, line.text);
                    else if (event.key === Qt.Key_Escape)
                        rootQookbookWeek.dismissed();
                    else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down)
                        rootQookbookWeek.stars = Math.max(0, Math.min(5, rootQookbookWeek.stars + (event.key === Qt.Key_Up ? 1 : -1)));
                    else if (event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab)
                        event.accepted = false;
                }

                Text {
                    visible: line.text.length === 0
                    color: rootQookbookWeek.st.faintColor
                    font: line.font
                    text: "less salt, for the next time"
                }
            }
            Rectangle {
                y: parent.height - 1
                width: parent.width
                height: 1
                color: rootQookbookWeek.st.accentColor
            }
        }
    }
    Small {
        objectName: "told"
        visible: !question.visible
        x: rootQookbookWeek.complaint ? 0 : heading.width + 24
        y: rootQookbookWeek.complaint ? 0 : 5
        width: parent.width - x
        horizontalAlignment: rootQookbookWeek.complaint ? Text.AlignLeft : Text.AlignRight
        wrapMode: rootQookbookWeek.complaint ? Text.Wrap : Text.NoWrap
        maximumLineCount: 2
        color: rootQookbookWeek.complaint ? rootQookbookWeek.st.errorColor : rootQookbookWeek.guide || rootQookbookWeek.hand ? rootQookbookWeek.st.accentColor : rootQookbookWeek.st.faintColor
        text: {
            if (rootQookbookWeek.complaint)
                return rootQookbookWeek.complaint;
            if (!rootQookbookWeek.guide)
                return rootQookbookWeek.hand ? "Drop it on a day" : (rootQookbookWeek.period ? "Ctrl+L  back to the recipe" : "Ctrl+L  shopping list") + "  ·  Ctrl+← →  another week";
            const day = rootQookbookWeek.start + rootQookbookWeek.guide.day;
            const there = Meals.at(rootQookbookWeek.meals, day, rootQookbookWeek.guide.meal);

            return Meals.short(day) + ", " + Meals.MEALS[rootQookbookWeek.guide.meal] + ": " + (there.length === 0 ? rootQookbookWeek.hand ? rootQookbookWeek.hand.title : "nothing yet"
                : rootQookbookWeek.hand && there.some(meal => meal.cook && meal.title === rootQookbookWeek.hand.title) ? rootQookbookWeek.hand.title + " is there already"
                : rootQookbookWeek.hand ? there.map(meal => meal.title).concat([rootQookbookWeek.hand.title]).join(" + ")
                : (there.length > 1 ? (rootQookbookWeek.dishAt + 1) + " of " + there.length + ", Tab: the next  ·  " : "") + Meals.said(there[rootQookbookWeek.dishAt] || there[0]));
        }
    }

    Rectangle {
        visible: rootQookbookWeek.period !== null && rootQookbookWeek.period.last >= rootQookbookWeek.period.first
        x: rootQookbookWeek.labelWidth + (rootQookbookWeek.period ? rootQookbookWeek.period.first : 0) * rootQookbookWeek.dayWidth
        y: 34
        width: (rootQookbookWeek.period ? rootQookbookWeek.period.last - rootQookbookWeek.period.first + 1 : 1) * rootQookbookWeek.dayWidth - 4
        height: parent.height - y
        radius: 14
        color: rootQookbookWeek.st.guideColor

        Behavior on width {
            NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
            }
        }
    }

    // The line from the left. The one from above is in its day.
    Rectangle {
        visible: rootQookbookWeek.guide !== null
        x: -10
        y: rootQookbookWeek.rowsY + (rootQookbookWeek.guide ? rootQookbookWeek.guide.meal : 0) * rootQookbookWeek.rowHeight
        width: parent.width + 14
        height: rootQookbookWeek.rowHeight
        radius: 14
        color: rootQookbookWeek.st.guideColor

        Behavior on y {
            NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
            }
        }
    }
    Rectangle {
        visible: rootQookbookWeek.guide !== null
        x: rootQookbookWeek.labelWidth + (rootQookbookWeek.guide ? rootQookbookWeek.guide.day : 0) * rootQookbookWeek.dayWidth
        y: 34
        width: rootQookbookWeek.dayWidth - 4
        height: parent.height - y
        radius: 14
        color: rootQookbookWeek.st.guideColor

        Behavior on x {
            NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
            }
        }
    }

    Repeater {
        model: Meals.MEALS

        Small {
            id: label

            required property string modelData
            required property int index
            readonly property bool isHere: rootQookbookWeek.guide !== null && rootQookbookWeek.guide.meal === index

            y: rootQookbookWeek.rowsY + (index + 0.5) * rootQookbookWeek.rowHeight - height / 2
            color: isHere ? rootQookbookWeek.st.accentColor : rootQookbookWeek.st.dimColor
            font.pixelSize: 14
            font.bold: isHere
            text: modelData

            PlacesKeyCap {
                y: parent.height + 2
                pt: rootQookbookWeek.st.keyCap
                shown: rootQookbookWeek.showKeys
                text: "Alt+" + label.modelData[0].toUpperCase()
            }
        }
    }

    Repeater {
        model: 7

        Item {
            id: column

            required property int index
            readonly property int day: rootQookbookWeek.start + index
            readonly property bool isToday: day === rootQookbookWeek.today
            readonly property bool isHere: rootQookbookWeek.guide !== null && rootQookbookWeek.guide.day === index

            x: rootQookbookWeek.labelWidth + index * rootQookbookWeek.dayWidth
            y: 34
            width: rootQookbookWeek.dayWidth - 4
            height: rootQookbookWeek.height - y

            Small {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6
                font.pixelSize: 14
                font.bold: column.isHere
                color: column.isHere ? rootQookbookWeek.st.accentColor : column.isToday ? rootQookbookWeek.st.textColor : rootQookbookWeek.isMine ? rootQookbookWeek.st.dimColor : rootQookbookWeek.st.faintColor
                text: Meals.short(column.day) + (column.isToday ? " · today" : "")
            }
            PlacesKeyCap {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 26
                z: 1
                pt: rootQookbookWeek.st.keyCap
                shown: rootQookbookWeek.showKeys
                text: "Alt+" + (column.index + 1)
            }

            Repeater {
                model: 3

                Item {
                    id: cell

                    required property int index
                    readonly property var there: Meals.at(rootQookbookWeek.meals, column.day, index)
                    readonly property bool isHere: column.isHere && rootQookbookWeek.guide.meal === index
                    // Two dishes stand one behind the other.
                    readonly property int plate: rootQookbookWeek.discSize - (there.length > 1 ? 12 : 0)

                    y: rootQookbookWeek.rowsY - column.y + index * rootQookbookWeek.rowHeight
                    width: column.width
                    height: rootQookbookWeek.rowHeight

                    Rectangle {
                        anchors.centerIn: parent
                        visible: cell.there.length === 0 && !cell.isHere
                        width: 7
                        height: 7
                        radius: 3.5
                        color: rootQookbookWeek.isMine ? rootQookbookWeek.st.faintColor : rootQookbookWeek.st.lineColor
                    }
                    QookbookPlate {
                        anchors.centerIn: parent
                        visible: cell.isHere && rootQookbookWeek.hand !== null && cell.there.length === 0
                        width: rootQookbookWeek.discSize
                        opacity: 0.6
                        st: rootQookbookWeek.st
                        title: visible ? rootQookbookWeek.hand.title : ""
                        cover: rootQookbookWeek.coverOf(title)
                    }
                    Repeater {
                        model: cell.there.slice(0, 3)

                        Item {
                            id: dish

                            required property var modelData
                            required property int index
                            readonly property int many: Math.min(3, cell.there.length)
                            readonly property bool isBehind: cell.isHere && rootQookbookWeek.hand === null && index !== rootQookbookWeek.dishAt

                            z: isBehind ? 0 : 1
                            scale: isBehind ? 0.8 : 1
                            x: (cell.width - width) / 2 + (index - (many - 1) / 2) * 20
                            anchors.verticalCenter: parent.verticalCenter
                            width: cell.plate
                            height: cell.plate

                            QookbookPlate {
                                width: parent.width
                                // What is left is not cooked again.
                                opacity: dish.modelData.key === rootQookbookWeek.leaving ? 0.2 : dish.modelData.cook ? 1 : 0.45
                                st: rootQookbookWeek.st
                                title: dish.modelData.title
                                cover: rootQookbookWeek.coverOf(title)
                            }
                            Rectangle {
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                visible: dish.modelData.done
                                width: 18
                                height: 18
                                radius: 9
                                color: rootQookbookWeek.st.quickColor

                                Text {
                                    anchors.centerIn: parent
                                    color: rootQookbookWeek.st.onAccentColor
                                    font.pixelSize: 12
                                    font.bold: true
                                    text: "✓"
                                }
                            }
                        }
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        visible: cell.isHere
                        width: rootQookbookWeek.discSize + 8 + Math.max(0, Math.min(3, cell.there.length) - 1) * 20
                        height: rootQookbookWeek.discSize + 8
                        radius: height / 2
                        color: "transparent"
                        border.width: 2
                        border.color: rootQookbookWeek.st.accentColor
                    }
                }
            }
        }
    }

    // One for all the days: theirs may go while a meal is carried to another week.
    QookbookDrag {
        y: 34
        width: parent.width
        height: parent.height - y
        onTaken: (x, y) => {
            const at = rootQookbookWeek.hit(x, y + this.y);
            const meal = at ? Meals.at(rootQookbookWeek.meals, rootQookbookWeek.start + at.day, at.meal)[at.dish] : null;

            if (meal)
                rootQookbookWeek.lifted(meal);
        }
        onMovedTo: (x, y) => rootQookbookWeek.dragged(x, y + this.y)
        onLetGo: done => rootQookbookWeek.dropped(done)
        onTapped: (x, y) => {
            const at = rootQookbookWeek.hit(x, y + this.y);

            if (at)
                rootQookbookWeek.picked(at.day, at.meal, at.dish);
        }
    }
}
