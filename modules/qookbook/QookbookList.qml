import QtQuick
import "../places"
import "QookbookShopping.js" as Shopping

// The shopping list in the card beside the shelves. QookbookBody has its keys; only the line for
// something of your own holds the keyboard itself.
Item {
    id: rootQookbookList

    required property QtObject st
    property string title: ""
    property var dishes: []
    property var missing: []
    property var rows: []
    property int current: 0
    property bool isSaved: false
    property bool wasSaved: false
    // A QR code as SVG, or "".
    property string code: ""
    property string complaint: ""
    // What just worked.
    property string news: ""
    // You are typing something of your own.
    property bool adding: false
    // The printers to choose from, and which; -1 is no question.
    property var printers: []
    property int printerAt: -1
    property bool showKeys: false

    readonly property var groups: Shopping.groups(rows)
    readonly property int toBuy: rows.filter(row => !row.home && !row.done).length

    signal ticked(int index)
    signal added(string text)
    signal dismissed

    onAddingChanged: {
        line.text = "";
        if (adding)
            line.forceActiveFocus();
    }
    onCurrentChanged: Qt.callLater(follow)

    component Small: Text {
        color: rootQookbookList.st.dimColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 15
    }

    // Keeps the row you are at on the page.
    function follow() {
        const wanted = find(list, current);

        if (!wanted)
            return;
        const y = wanted.mapToItem(list, 0, 0).y;

        if (y < flick.contentY + 40)
            flick.contentY = Math.max(0, y - 40);
        else if (y + wanted.height > flick.contentY + flick.height - 20)
            flick.contentY = Math.min(Math.max(0, list.height - flick.height), y + wanted.height - flick.height + 20);
    }

    function find(item, place): Item {
        for (const child of item.children) {
            if (child.rowPlace === place)
                return child;
            const inside = find(child, place);

            if (inside)
                return inside;
        }
        return null;
    }

    Column {
        id: heading

        width: parent.width
        spacing: 6

        Text {
            color: rootQookbookList.st.textColor
            font.family: rootQookbookList.st.capsFamily
            font.pixelSize: 40
            font.letterSpacing: 1
            text: "SHOPPING LIST"
        }
        Small {
            width: parent.width
            font.pixelSize: 16
            text: [rootQookbookList.title, rootQookbookList.toBuy === 1 ? "1 thing to buy" : rootQookbookList.toBuy + " things to buy"].concat(rootQookbookList.dishes.length > 0 ? [rootQookbookList.dishes.join(", ")] : []).join("  ·  ")
        }
        Text {
            objectName: "state"
            width: parent.width
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.pixelSize: 15
            color: rootQookbookList.complaint ? rootQookbookList.st.errorColor : rootQookbookList.printerAt >= 0 || !rootQookbookList.isSaved ? rootQookbookList.st.accentColor : rootQookbookList.st.dimColor
            text: {
                if (rootQookbookList.complaint)
                    return rootQookbookList.complaint;
                if (rootQookbookList.printerAt >= 0)
                    return "Print it on  ‹ " + (rootQookbookList.printers[rootQookbookList.printerAt] || "") + " ›  ?   Enter: yes" + (rootQookbookList.printers.length > 1 ? "  ·  ← →: another printer" : "") + "  ·  Esc: no";
                if (rootQookbookList.news)
                    return rootQookbookList.news;
                if (rootQookbookList.rows.length === 0)
                    return "";
                return rootQookbookList.isSaved ? "In Logseq, on the page Shopping" : rootQookbookList.wasSaved ? "The plan is not what you saved any more. Ctrl+S writes the list again; what you ticked off stays." : "Not in Logseq yet. Ctrl+S saves it there, and so does the first thing you tick off.";
            }
        }
        Text {
            width: parent.width
            visible: rootQookbookList.missing.length > 0
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: rootQookbookList.st.errorColor
            font.pixelSize: 15
            text: "Nothing is here for " + rootQookbookList.missing.join(", ") + ": Logseq has no recipe page with ingredients under that name."
        }
    }

    Flickable {
        id: flick

        y: heading.height + 22
        width: parent.width - (phone.visible ? phone.width + 28 : 0)
        height: parent.height - y
        contentHeight: list.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Behavior on contentY {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: list

            width: parent.width
            spacing: 18

            Text {
                width: parent.width
                visible: rootQookbookList.rows.length === 0
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                color: rootQookbookList.st.dimColor
                font.pixelSize: 17
                lineHeight: 1.3
                text: rootQookbookList.missing.length > 0 ? "" : "Nothing is planned for these days that still has to be cooked.\nCtrl+W goes to the week, where A puts a recipe on a day. Ctrl+← → shows another week."
            }

            Repeater {
                model: rootQookbookList.groups

                Column {
                    id: group

                    required property var modelData
                    required property int index
                    readonly property int first: rootQookbookList.groups.slice(0, index).reduce((sum, other) => sum + other[1].length, 0)
                    readonly property bool isHome: modelData[0] === Shopping.HOME

                    width: list.width
                    spacing: 2

                    Text {
                        bottomPadding: 4
                        color: group.isHome ? rootQookbookList.st.dimColor : rootQookbookList.st.accentColor
                        font.family: rootQookbookList.st.capsFamily
                        font.pixelSize: 20
                        font.letterSpacing: 0.5
                        textFormat: Text.PlainText
                        text: group.modelData[0].toUpperCase()
                    }

                    Repeater {
                        model: group.isHome ? [] : group.modelData[1]

                        Rectangle {
                            id: row

                            required property var modelData
                            required property int index
                            readonly property int rowPlace: group.first + index
                            readonly property bool isHere: rootQookbookList.current === rowPlace && !rootQookbookList.adding

                            width: list.width
                            height: 30
                            radius: 8
                            color: isHere ? rootQookbookList.st.guideColor : "transparent"

                            Rectangle {
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                radius: 4
                                color: row.modelData.done ? rootQookbookList.st.accentColor : "transparent"
                                border.width: 1.5
                                border.color: row.modelData.done || row.isHere ? rootQookbookList.st.accentColor : rootQookbookList.st.faintColor

                                Text {
                                    anchors.centerIn: parent
                                    visible: row.modelData.done
                                    color: rootQookbookList.st.onAccentColor
                                    font.pixelSize: 12
                                    font.bold: true
                                    text: "✓"
                                }
                            }
                            Small {
                                id: howMuch

                                x: 34
                                width: 96
                                anchors.verticalCenter: parent.verticalCenter
                                horizontalAlignment: Text.AlignRight
                                fontSizeMode: Text.HorizontalFit
                                minimumPixelSize: 10
                                opacity: row.modelData.done ? 0.45 : 1
                                color: rootQookbookList.st.accentColor
                                font.pixelSize: 17
                                text: row.modelData.said
                            }
                            Text {
                                id: what

                                x: row.modelData.own ? 34 : 142
                                width: Math.min(implicitWidth, parent.width - x - 8)
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                opacity: row.modelData.done ? 0.45 : 1
                                color: rootQookbookList.st.textColor
                                font.pixelSize: 17
                                font.strikeout: row.modelData.done
                                text: row.modelData.name
                            }
                            Small {
                                x: what.x + what.width + 12
                                width: parent.width - x - 8
                                anchors.baseline: what.baseline
                                visible: width > 40
                                color: row.modelData.before ? rootQookbookList.st.accentColor : rootQookbookList.st.faintColor
                                font.pixelSize: 13
                                text: row.modelData.before ? "you ticked off " + row.modelData.before : row.modelData.dishes.join(", ")
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: rootQookbookList.ticked(row.rowPlace)
                            }
                        }
                    }

                    // What is at home is only to look at, so it needs no rows.
                    Flow {
                        width: parent.width
                        visible: group.isHome
                        spacing: 6

                        Repeater {
                            model: group.isHome ? group.modelData[1] : []

                            Rectangle {
                                id: pill

                                required property var modelData
                                required property int index
                                readonly property int rowPlace: group.first + index
                                readonly property bool isHere: rootQookbookList.current === rowPlace && !rootQookbookList.adding

                                width: Math.min(list.width, label.implicitWidth + 20)
                                height: 27
                                radius: 13.5
                                color: isHere ? rootQookbookList.st.guideColor : rootQookbookList.st.fieldColor
                                border.width: isHere ? 1.5 : 0
                                border.color: rootQookbookList.st.accentColor

                                Small {
                                    id: label

                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width - 16)
                                    color: pill.isHere ? rootQookbookList.st.textColor : rootQookbookList.st.dimColor
                                    font.pixelSize: 14
                                    text: Shopping.said(pill.modelData)
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: rootQookbookList.ticked(pill.rowPlace)
                                }
                            }
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: 32
                visible: rootQookbookList.adding

                TextInput {
                    id: line

                    objectName: "more"
                    x: 34
                    width: parent.width - 42
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    maximumLength: 120
                    color: rootQookbookList.st.textColor
                    selectionColor: Qt.alpha(rootQookbookList.st.accentColor, 0.3)
                    font.family: rootQookbookList.st.machineFamily
                    font.pixelSize: 18

                    // Every key stays here, or the page would take it for one of its own.
                    Keys.onPressed: event => {
                        event.accepted = true;
                        if (event.key === Qt.Key_Escape || ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && text.trim().length === 0)) {
                            rootQookbookList.dismissed();
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            rootQookbookList.added(text.trim());
                            text = "";
                        } else if (event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab) {
                            event.accepted = false;
                        }
                    }

                    Text {
                        visible: line.text.length === 0
                        color: rootQookbookList.st.faintColor
                        font: line.font
                        text: "coffee, toilet paper…"
                    }
                }
                Rectangle {
                    x: 34
                    y: parent.height - 1
                    width: parent.width - 42
                    height: 1
                    color: rootQookbookList.st.accentColor
                }
            }
        }
    }

    Column {
        id: phone

        x: parent.width - width
        y: flick.y + 4
        width: 240
        spacing: 12
        visible: rootQookbookList.code.length > 0

        Rectangle {
            width: parent.width
            height: width
            radius: 18
            color: "white"

            Image {
                anchors.fill: parent
                anchors.margins: 10
                // As many dots as the screen has there, or the squares get uneven and the phone cannot read them.
                sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
                source: rootQookbookList.code ? "data:image/svg+xml;utf8," + encodeURIComponent(rootQookbookList.code) : ""
            }
        }
        Small {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            font.pixelSize: 14
            text: "Point the phone at it, and it has what is still to buy. No cloud, no app."
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Repeater {
                model: ["^C  copy it", "^P  print it", "^S  save it in Logseq"]

                PlacesKeyCap {
                    required property string modelData

                    pt: rootQookbookList.st.keyCap
                    shown: rootQookbookList.showKeys
                    text: modelData
                }
            }
        }
    }
}
