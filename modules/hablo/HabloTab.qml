import QtQuick

// One tab in the window's tab bar. A file of its own: as an inline component named
// TabButton it collided with Qt's own TabButton and the whole config failed to load.
Rectangle {
    id: rootHabloTab

    required property QtObject window
    required property string modelData
    readonly property QtObject st: window.st
    readonly property bool active: window.task === modelData
    // The ladder tab carries the current word's rungs while it is open: the dots
    // used to sit beside it and had nowhere to go.
    readonly property bool showsRungs: modelData === "ladder" && active

    width: Math.max(st.tabWidth, tabContent.implicitWidth + st.tabPadding * 2)
    height: st.tabHeight
    radius: st.tabRadius
    color: active ? st.levelActiveColor : tabHover.hovered ? st.hoverColor : "transparent"
    border.width: 1
    border.color: active ? st.accentColor : st.borderColor

    HoverHandler {
        id: tabHover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: rootHabloTab.window.taskRequested(rootHabloTab.modelData)
    }

    Row {
        id: tabContent

        anchors.centerIn: parent
        spacing: rootHabloTab.st.accentKeySpacing * 2

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootHabloTab.window.service.ui(rootHabloTab.window.interfaceLanguage, rootHabloTab.modelData)
            color: rootHabloTab.active ? rootHabloTab.st.accentColor : rootHabloTab.st.secondaryTextColor
            font.pixelSize: rootHabloTab.st.headerPixelSize
        }

        Row {
            visible: rootHabloTab.showsRungs
            anchors.verticalCenter: parent.verticalCenter
            spacing: rootHabloTab.st.carnetDotSpacing

            Repeater {
                model: rootHabloTab.showsRungs ? rootHabloTab.window.service.rungTasks.length : 0

                Rectangle {
                    required property int index

                    width: rootHabloTab.st.rungDotSize
                    height: rootHabloTab.st.rungDotSize
                    radius: width / 2
                    color: index < rootHabloTab.window.currentRung ? rootHabloTab.st.accentColor : "transparent"
                    border.width: 1
                    border.color: index <= rootHabloTab.window.currentRung ? rootHabloTab.st.accentColor : rootHabloTab.st.secondaryTextColor
                }
            }
        }
    }
}
