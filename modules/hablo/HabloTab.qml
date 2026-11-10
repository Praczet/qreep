import QtQuick

// One tab in the window's tab bar. A file of its own: as an inline component named
// TabButton it collided with Qt's own TabButton and the whole config failed to load.
Rectangle {
    id: rootHabloTab

    required property QtObject window
    required property string modelData
    readonly property QtObject st: window.st
    readonly property bool active: window.task === modelData

    width: Math.max(st.tabWidth, tabLabel.implicitWidth + st.tabPadding * 2)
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

    Text {
        id: tabLabel

        anchors.centerIn: parent
        text: rootHabloTab.window.service.ui(rootHabloTab.window.interfaceLanguage, rootHabloTab.modelData)
        color: rootHabloTab.active ? rootHabloTab.st.accentColor : rootHabloTab.st.secondaryTextColor
        font.pixelSize: rootHabloTab.st.headerPixelSize
    }
}
