import QtQuick

// F1: the keys of the tab on screen on the left, the ones that work everywhere on
// the right. Text comes from the pack's "help" section, like every other string.
// F1 again or Escape closes it.
FocusScope {
    id: rootHabloHelp

    required property QtObject st
    required property QtObject service
    required property string interfaceLanguage
    // The tab as chosen (ladder stays ladder) and the game actually on screen.
    required property string task
    required property string shownTask

    signal closeRequested

    readonly property var help: service.pack && service.pack.help ? service.pack.help[interfaceLanguage] || {} : {}
    readonly property var taskKeys: help[shownTask] || []
    readonly property var globalKeys: help.global || []

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_F1) {
            rootHabloHelp.closeRequested();
            event.accepted = true;
        }
    }

    component KeyList: HabloCard {
        id: keyList

        required property string title
        required property var rows
        property string note: ""

        st: rootHabloHelp.st

        Text {
            width: parent.width
            text: keyList.title
            color: rootHabloHelp.st.accentColor
            font.pixelSize: rootHabloHelp.st.metaPixelSize
            font.bold: true
        }

        Text {
            visible: keyList.note.length > 0
            width: parent.width
            text: keyList.note
            color: rootHabloHelp.st.secondaryTextColor
            font.pixelSize: rootHabloHelp.st.headerPixelSize
            wrapMode: Text.WordWrap
        }

        Column {
            width: parent.width
            spacing: rootHabloHelp.st.helpRowSpacing

            Repeater {
                model: keyList.rows

                Item {
                    id: keyRow

                    required property var modelData

                    width: parent.width
                    height: Math.max(keyChip.height, actionText.implicitHeight)

                    Rectangle {
                        id: keyChip

                        width: keyText.implicitWidth + rootHabloHelp.st.sectionSpacing
                        height: keyText.implicitHeight + rootHabloHelp.st.accentKeySpacing * 2
                        radius: rootHabloHelp.st.controlRadius
                        color: "transparent"
                        border.width: 1
                        border.color: rootHabloHelp.st.borderColor

                        Text {
                            id: keyText

                            anchors.centerIn: parent
                            text: keyRow.modelData[0]
                            color: rootHabloHelp.st.primaryTextColor
                            font.pixelSize: rootHabloHelp.st.headerPixelSize
                            font.bold: true
                        }
                    }

                    Text {
                        id: actionText

                        anchors.left: parent.left
                        anchors.leftMargin: rootHabloHelp.st.helpKeyWidth + rootHabloHelp.st.sectionSpacing
                        anchors.right: parent.right
                        anchors.verticalCenter: keyChip.verticalCenter
                        text: keyRow.modelData[1]
                        color: rootHabloHelp.st.primaryTextColor
                        font.pixelSize: rootHabloHelp.st.headerPixelSize
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: rootHabloHelp.st.panelPadding
        anchors.topMargin: rootHabloHelp.st.sectionSpacing

        Text {
            id: title

            text: rootHabloHelp.t("help") + " · " + rootHabloHelp.t(rootHabloHelp.task)
            color: rootHabloHelp.st.primaryTextColor
            font.pixelSize: rootHabloHelp.st.titlePixelSize
            font.weight: Font.DemiBold
        }

        Row {
            anchors.top: title.bottom
            anchors.topMargin: rootHabloHelp.st.sectionSpacing
            width: parent.width
            spacing: rootHabloHelp.st.sectionSpacing

            KeyList {
                width: (parent.width - parent.spacing) / 2
                title: rootHabloHelp.t(rootHabloHelp.shownTask)
                rows: rootHabloHelp.taskKeys
                // The ladder picks the game; say so before that game's keys.
                note: rootHabloHelp.task === "ladder" ? rootHabloHelp.help.ladderNote || "" : ""
            }

            KeyList {
                width: (parent.width - parent.spacing) / 2
                title: rootHabloHelp.t("helpEverywhere")
                rows: rootHabloHelp.globalKeys
            }
        }

        Text {
            anchors.bottom: parent.bottom
            width: parent.width
            text: rootHabloHelp.t("hintHelp")
            color: rootHabloHelp.st.secondaryTextColor
            font.pixelSize: rootHabloHelp.st.hintPixelSize
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
