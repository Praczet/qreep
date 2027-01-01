import QtQuick
import "../../components"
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
    // You are in it: this day, this meal, and the recipe you carry or null.
    property bool walking: false
    property int dayAt: 0
    property int mealAt: 0
    property var hand: null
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

    signal picked(int day, int meal)

    component Small: Text {
        color: rootQookbookWeek.st.dimColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 15
    }

    // A dish on its round plate: its photo, or its first letter on the cloth it has on the shelf.
    component Disc: Rectangle {
        id: disc

        property string title: ""
        readonly property var recipe: rootQookbookWeek.recipes.find(one => !one.draft && one.title === title) || null

        height: width
        radius: width / 2
        color: rootQookbookWeek.st.cloth(title)

        Text {
            anchors.centerIn: parent
            color: rootQookbookWeek.st.gildingColor
            font.family: rootQookbookWeek.st.capsFamily
            font.pixelSize: disc.width * 0.46
            textFormat: Text.PlainText
            text: disc.title.slice(0, 1).toUpperCase()
        }
        QyPicture {
            enabled: false
            size: disc.width
            tone: rootQookbookWeek.st.textColor
            iconFontFamily: rootQookbookWeek.st.iconFontFamily
            pictures: disc.recipe && disc.recipe.cover ? [{ url: "file://" + disc.recipe.cover.split("/").map(encodeURIComponent).join("/") }] : []
        }
    }

    Row {
        id: heading

        spacing: 14
        visible: rootQookbookWeek.complaint.length === 0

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
    Small {
        objectName: "told"
        x: rootQookbookWeek.complaint ? 0 : heading.width + 24
        y: rootQookbookWeek.complaint ? 0 : 5
        width: parent.width - x
        horizontalAlignment: rootQookbookWeek.complaint ? Text.AlignLeft : Text.AlignRight
        wrapMode: rootQookbookWeek.complaint ? Text.Wrap : Text.NoWrap
        maximumLineCount: 2
        color: rootQookbookWeek.complaint ? rootQookbookWeek.st.errorColor : rootQookbookWeek.walking ? rootQookbookWeek.st.accentColor : rootQookbookWeek.st.faintColor
        text: {
            if (rootQookbookWeek.complaint)
                return rootQookbookWeek.complaint;
            if (!rootQookbookWeek.walking)
                return "Ctrl+← →  another week";
            const day = rootQookbookWeek.start + rootQookbookWeek.dayAt;
            const there = Meals.at(rootQookbookWeek.meals, day, rootQookbookWeek.mealAt);

            return Meals.short(day) + ", " + Meals.MEALS[rootQookbookWeek.mealAt] + ": " + (there.length > 0 ? there.map(Meals.said).join("; ") : "nothing yet");
        }
    }

    Repeater {
        model: Meals.MEALS

        Small {
            required property string modelData
            required property int index

            y: rootQookbookWeek.rowsY + (index + 0.5) * rootQookbookWeek.rowHeight - height / 2
            font.pixelSize: 14
            text: modelData
        }
    }

    Repeater {
        model: 7

        Item {
            id: column

            required property int index
            readonly property int day: rootQookbookWeek.start + index
            readonly property bool isToday: day === rootQookbookWeek.today

            x: rootQookbookWeek.labelWidth + index * rootQookbookWeek.dayWidth
            y: 34
            width: rootQookbookWeek.dayWidth - 4
            height: rootQookbookWeek.height - y

            Rectangle {
                anchors.fill: parent
                visible: column.isToday
                radius: 14
                color: Qt.alpha(rootQookbookWeek.st.accentColor, 0.08)
            }
            Small {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6
                font.pixelSize: 14
                color: column.isToday ? rootQookbookWeek.st.accentColor : rootQookbookWeek.isMine ? rootQookbookWeek.st.dimColor : rootQookbookWeek.st.faintColor
                text: Meals.short(column.day)
            }

            Repeater {
                model: 3

                Item {
                    id: cell

                    required property int index
                    readonly property var there: Meals.at(rootQookbookWeek.meals, column.day, index)
                    readonly property bool isHere: rootQookbookWeek.walking && rootQookbookWeek.dayAt === column.index && rootQookbookWeek.mealAt === index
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
                    Disc {
                        anchors.centerIn: parent
                        visible: cell.isHere && rootQookbookWeek.hand !== null && cell.there.length === 0
                        width: rootQookbookWeek.discSize
                        opacity: 0.6
                        title: visible ? rootQookbookWeek.hand.title : ""
                    }
                    Repeater {
                        model: cell.there.slice(-3)

                        Item {
                            id: dish

                            required property var modelData
                            required property int index
                            readonly property int many: Math.min(3, cell.there.length)

                            x: (cell.width - width) / 2 + (index - (many - 1) / 2) * 20
                            anchors.verticalCenter: parent.verticalCenter
                            width: cell.plate
                            height: cell.plate

                            Disc {
                                width: parent.width
                                // What is left is not cooked again.
                                opacity: dish.modelData.cook ? 1 : 0.45
                                title: dish.modelData.title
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
                    MouseArea {
                        anchors.fill: parent
                        onClicked: rootQookbookWeek.picked(column.index, cell.index)
                    }
                }
            }
        }
    }
}
