import QtQuick
import "../../components"

// Every text you keep, and a form for the next one.
Item {
    id: rootByMyHeartLibrary

    required property QtObject st
    required property QtObject service
    required property QreepEntrance entrance
    property int selected: 0
    property string accent: "en-gb"
    readonly property var rows: service.texts.concat([{ slug: "", title: "Add a text", adds: true }])
    readonly property bool canKeep: titleField.currentText.trim().length > 0 && bodyText.text.trim().length > 0

    function move(step) {
        selected = Math.max(0, Math.min(rows.length - 1, selected + step));
        list.positionViewAtIndex(selected, ListView.Contain);
    }

    function openSelected() {
        choose(rows[selected]);
    }

    function choose(row) {
        if (row.adds) {
            service.error = "";
            service.adding = true;
            titleField.focusField();
        } else if (!row.problem) {
            service.open(row.slug);
        }
    }

    Connections {
        target: rootByMyHeartLibrary.service

        function onAdded() {
            titleField.text = "";
            authorField.text = "";
            bodyText.text = "";
        }
    }

    Column {
        width: parent.width
        spacing: 4
        opacity: rootByMyHeartLibrary.entrance.shown(0)
        transform: Translate {
            y: rootByMyHeartLibrary.entrance.rise(0)
        }

        Text {
            text: rootByMyHeartLibrary.service.adding ? "A new text" : "By my heart"
            color: rootByMyHeartLibrary.st.textColor
            font.pixelSize: 44
            font.weight: Font.Light
        }
    }

    ListView {
        id: list

        anchors.fill: parent
        anchors.topMargin: 100
        visible: !rootByMyHeartLibrary.service.adding
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        opacity: rootByMyHeartLibrary.entrance.shown(1)
        transform: Translate {
            y: rootByMyHeartLibrary.entrance.rise(1)
        }
        model: rootByMyHeartLibrary.rows
        currentIndex: rootByMyHeartLibrary.selected
        highlightMoveDuration: 260
        highlight: Rectangle {
            radius: 20
            color: rootByMyHeartLibrary.st.look.selectedColor
        }

        delegate: Item {
            id: row

            required property var modelData
            required property int index

            width: list.width
            height: 84

            Column {
                x: 24
                width: parent.width - 320
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: parent.width
                    text: row.modelData.adds ? "+  " + row.modelData.title : row.modelData.title
                    textFormat: Text.PlainText
                    color: row.modelData.adds ? rootByMyHeartLibrary.st.dimColor : rootByMyHeartLibrary.st.textColor
                    font.pixelSize: 24
                    font.weight: Font.Light
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: text.length > 0
                    text: row.modelData.problem || row.modelData.author || ""
                    textFormat: Text.PlainText
                    color: row.modelData.problem ? rootByMyHeartLibrary.st.errorColor : rootByMyHeartLibrary.st.faintColor
                    font.pixelSize: 14
                    elide: Text.ElideRight
                }
            }

            ByMyHeartPlant {
                id: plant

                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                visible: !row.modelData.adds && !row.modelData.problem
                opened: row.modelData.opened || 0
                learned: Boolean(row.modelData.learned)
                tone: rootByMyHeartLibrary.st.plantColor
                reveal: rootByMyHeartLibrary.entrance.reveal(1)
            }

            Text {
                anchors.right: plant.left
                anchors.rightMargin: 22
                anchors.verticalCenter: parent.verticalCenter
                visible: !row.modelData.adds && !row.modelData.problem
                text: row.modelData.passages + (row.modelData.passages === 1 ? " passage" : " passages") + (row.modelData.spoken < row.modelData.sentences ? "  ·  no voice yet" : "")
                color: rootByMyHeartLibrary.st.faintColor
                font.pixelSize: 14
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: rootByMyHeartLibrary.selected = row.index
                onClicked: rootByMyHeartLibrary.choose(row.modelData)
            }
        }
    }

    Item {
        anchors.fill: parent
        anchors.topMargin: 90
        visible: rootByMyHeartLibrary.service.adding

        Row {
            id: fields

            spacing: 14

            QyTextField {
                id: titleField

                width: 340
                tokens: rootByMyHeartLibrary.st.look
                placeholder: "Title"
            }

            QyTextField {
                id: authorField

                width: 260
                tokens: rootByMyHeartLibrary.st.look
                placeholder: "Author"
            }

            QySegmented {
                tokens: rootByMyHeartLibrary.st.look
                options: rootByMyHeartLibrary.service.accents.map(entry => entry.label)
                current: (rootByMyHeartLibrary.service.accents.find(entry => entry.id === rootByMyHeartLibrary.accent) || { label: "" }).label
                onPicked: option => rootByMyHeartLibrary.accent = rootByMyHeartLibrary.service.accents.find(entry => entry.label === option).id
            }
        }

        Rectangle {
            anchors.top: fields.bottom
            anchors.bottom: keepRow.top
            anchors.topMargin: 18
            anchors.bottomMargin: 18
            width: parent.width
            radius: rootByMyHeartLibrary.st.radius
            color: rootByMyHeartLibrary.st.cardColor

            Flickable {
                id: bodyFlick

                anchors.fill: parent
                anchors.margins: 26
                contentHeight: bodyText.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                TextEdit {
                    id: bodyText

                    width: bodyFlick.width
                    height: Math.max(bodyFlick.height, implicitHeight)
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    color: rootByMyHeartLibrary.st.textColor
                    selectionColor: rootByMyHeartLibrary.st.look.selectedColor
                    font.pixelSize: 18
                    font.weight: Font.Light
                    // Tab leaves the text: nobody recites one.
                    KeyNavigation.priority: KeyNavigation.BeforeItem
                    KeyNavigation.tab: titleField
                    onCursorRectangleChanged: {
                        if (cursorRectangle.y < bodyFlick.contentY)
                            bodyFlick.contentY = cursorRectangle.y;
                        else if (cursorRectangle.y + cursorRectangle.height > bodyFlick.contentY + bodyFlick.height)
                            bodyFlick.contentY = cursorRectangle.y + cursorRectangle.height - bodyFlick.height;
                    }
                }

                Text {
                    visible: bodyText.text.length === 0
                    text: "Paste it here. An empty line starts a new passage."
                    color: rootByMyHeartLibrary.st.faintColor
                    font: bodyText.font
                }
            }
        }

        Row {
            id: keepRow

            anchors.bottom: parent.bottom
            spacing: 12

            QyButton {
                tokens: rootByMyHeartLibrary.st.look
                text: "Keep it"
                enabled: rootByMyHeartLibrary.canKeep
                onClicked: rootByMyHeartLibrary.service.add(titleField.currentText, authorField.currentText, rootByMyHeartLibrary.accent, bodyText.text)
            }

            QyButton {
                tokens: rootByMyHeartLibrary.st.look
                text: "Cancel"
                onClicked: rootByMyHeartLibrary.service.adding = false
            }
        }
    }
}
