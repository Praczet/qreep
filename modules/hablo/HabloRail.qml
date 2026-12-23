import QtQuick
import "../../components" as Components

// The menu: the games, the Carnet apart from them because it is not one, and the days
// in a row at the bottom. Ctrl+1-8 pick the same things.
Item {
    id: rootHabloRail

    required property QtObject body
    readonly property QtObject st: body.st
    readonly property QtObject look: body.theme.modules.qyuiLook
    readonly property var icons: ({ hangman: "󰚌", puzzle: "󰐱", cover: "󰈈", definition: "󰉾", cards: "󰘸", ladder: "󰓍", understand: "󰗚", carnet: "󰠮" })
    readonly property int carnetGap: st.sectionSpacing

    function t(key) {
        return body.service.ui(body.interfaceLanguage, key);
    }

    function itemY(index) {
        return index * st.railItemHeight + (body.tabs[index] === "carnet" ? carnetGap : 0);
    }

    Item {
        id: brand

        width: parent.width
        height: rootHabloRail.st.titleHeight

        // The Qreep icon set's Hablo icon, in the theme's colours when Unclaimed
        // Bloom has recoloured it (docs/orbit-icons.md), the plain one otherwise.
        Image {
            id: badge

            property bool themedFailed: false

            anchors.verticalCenter: parent.verticalCenter
            width: rootHabloRail.st.brandBadgeSize
            height: rootHabloRail.st.brandBadgeSize
            sourceSize.width: width * 2
            sourceSize.height: height * 2
            fillMode: Image.PreserveAspectFit
            smooth: true
            // Off, or a new theme would keep showing the old colours.
            cache: false
            source: themedFailed ? rootHabloRail.st.iconPlain : rootHabloRail.st.iconThemed

            onStatusChanged: {
                if (status === Image.Error && !themedFailed)
                    themedFailed = true;
            }
        }

        Text {
            anchors.left: badge.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: "Q-Hablo"
            color: rootHabloRail.st.primaryTextColor
            font.pixelSize: rootHabloRail.st.brandTitlePixelSize
            font.weight: Font.DemiBold
        }
    }

    Text {
        id: slogan

        anchors.top: brand.bottom
        anchors.topMargin: 8
        width: parent.width
        text: rootHabloRail.t("slogan")
        color: rootHabloRail.st.faintTextColor
        font.pixelSize: rootHabloRail.st.brandSloganPixelSize
        wrapMode: Text.WordWrap
    }

    Item {
        id: list

        anchors.top: slogan.bottom
        anchors.topMargin: rootHabloRail.st.sectionSpacing
        width: parent.width
        height: rootHabloRail.itemY(rootHabloRail.body.tabs.length)

        Components.QyGlide {
            tokens: rootHabloRail.look
            width: parent.width
            rowHeight: rootHabloRail.st.railItemHeight
            targetY: rootHabloRail.itemY(rootHabloRail.body.tabs.indexOf(rootHabloRail.body.task))
        }

        Repeater {
            model: rootHabloRail.body.tabs

            Item {
                id: entry

                required property string modelData
                required property int index
                readonly property bool active: rootHabloRail.body.task === modelData
                readonly property bool showsRungs: modelData === "ladder" && active

                y: rootHabloRail.itemY(index)
                width: list.width
                height: rootHabloRail.st.railItemHeight

                Text {
                    id: entryIcon

                    anchors.verticalCenter: parent.verticalCenter
                    x: 14
                    width: 34
                    text: rootHabloRail.icons[entry.modelData] || ""
                    color: entry.active ? rootHabloRail.st.accentColor : rootHabloRail.st.secondaryTextColor
                    font.family: rootHabloRail.look.iconFontFamily
                    font.pixelSize: rootHabloRail.look.iconPixelSize
                }

                Text {
                    anchors.left: entryIcon.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootHabloRail.t(entry.modelData)
                    color: entry.active || entryMouse.containsMouse ? rootHabloRail.st.primaryTextColor : rootHabloRail.st.secondaryTextColor
                    font.pixelSize: rootHabloRail.st.metaPixelSize
                    font.weight: entry.active ? Font.DemiBold : Font.Normal
                }

                // The ladder carries the current word's rungs while it is open.
                Row {
                    visible: entry.showsRungs
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: rootHabloRail.st.carnetDotSpacing

                    Repeater {
                        model: entry.showsRungs ? rootHabloRail.body.service.rungTasks.length : 0

                        Rectangle {
                            required property int index

                            width: rootHabloRail.st.rungDotSize
                            height: rootHabloRail.st.rungDotSize
                            radius: width / 2
                            color: index < rootHabloRail.body.currentRung ? rootHabloRail.st.accentColor : "transparent"
                            border.width: 1
                            border.color: index <= rootHabloRail.body.currentRung ? rootHabloRail.st.accentColor : rootHabloRail.st.secondaryTextColor
                        }
                    }
                }

                MouseArea {
                    id: entryMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootHabloRail.body.taskRequested(entry.modelData)
                }
            }
        }
    }

    // Days in a row, straight from the log. Zero is shown too: it is true.
    Column {
        x: 14
        anchors.bottom: chips.top
        anchors.bottomMargin: rootHabloRail.st.sectionSpacing

        Text {
            text: rootHabloRail.body.service.streak
            color: rootHabloRail.body.service.streak > 0 ? rootHabloRail.st.accentColor : rootHabloRail.st.faintTextColor
            font.pixelSize: rootHabloRail.st.railStreakPixelSize
            font.weight: Font.DemiBold
        }

        Text {
            text: rootHabloRail.t("streakNow")
            color: rootHabloRail.st.faintTextColor
            font.pixelSize: rootHabloRail.st.headerPixelSize
        }
    }

    // The interface language (the word being learned stays what it is), the way
    // into F1 for anyone who has not met F1 yet, and window or full screen.
    Row {
        id: chips

        x: 10
        anchors.bottom: parent.bottom
        spacing: 8

        Repeater {
            model: [rootHabloRail.body.interfaceLanguage.toUpperCase(), "?", rootHabloRail.st.mode === "page" ? "⤡" : "⤢"]

            Rectangle {
                id: chip

                required property string modelData
                required property int index
                readonly property bool active: index === 1 && rootHabloRail.body.helpOpen

                width: rootHabloRail.st.languageBadgeSize
                height: width
                radius: width / 2
                color: active ? rootHabloRail.st.levelActiveColor : chipMouse.containsMouse ? rootHabloRail.st.hoverColor : rootHabloRail.st.tileColor

                Text {
                    anchors.centerIn: parent
                    text: chip.modelData
                    color: chip.active ? rootHabloRail.st.accentColor : rootHabloRail.st.secondaryTextColor
                    font.pixelSize: rootHabloRail.st.hintPixelSize
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: chipMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (chip.index === 0)
                            rootHabloRail.body.interfaceToggled();
                        else if (chip.index === 1)
                            rootHabloRail.body.helpOpen = !rootHabloRail.body.helpOpen;
                        else
                            rootHabloRail.body.modeToggleRequested();
                    }
                }
            }
        }
    }
}
