import QtQuick
import "../../components" as Components

// One setting. Shows what the theme says now, whoever set it, and reports what
// should change. Only a saved value gets a reset button.
Item {
    id: rootQyuiSettingRow

    required property QtObject tokens
    required property var row
    required property var value
    property int minimum: 0
    property bool modified: false
    property bool selected: false

    signal selectRequested
    signal valueRequested(var value)
    signal resetRequested

    height: tokens.settingRowHeight

    MouseArea {
        anchors.fill: parent
        onPressed: rootQyuiSettingRow.selectRequested()
    }

    Column {
        anchors {
            left: parent.left
            leftMargin: rootQyuiSettingRow.tokens.cardPadding + 2
            right: controls.left
            rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 3

        Text {
            width: parent.width
            text: rootQyuiSettingRow.row.label
            color: rootQyuiSettingRow.tokens.primaryTextColor
            font.pixelSize: rootQyuiSettingRow.tokens.bodyPixelSize + 1
            font.weight: rootQyuiSettingRow.selected ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: rootQyuiSettingRow.row.about
            color: rootQyuiSettingRow.tokens.secondaryTextColor
            font.pixelSize: rootQyuiSettingRow.tokens.metaPixelSize
            elide: Text.ElideRight
        }
    }

    Row {
        id: controls

        anchors {
            right: parent.right
            rightMargin: rootQyuiSettingRow.tokens.cardPadding + 2
            verticalCenter: parent.verticalCenter
        }
        spacing: 10

        // Keeps its place while invisible, so controls stay lined up down the page.
        Components.QyButton {
            anchors.verticalCenter: parent.verticalCenter
            opacity: rootQyuiSettingRow.modified ? 1 : 0
            enabled: rootQyuiSettingRow.modified
            tokens: rootQyuiSettingRow.tokens
            icon: "󰦛"
            onClicked: rootQyuiSettingRow.resetRequested()
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            // Many options need more room, or they would lie over the reset button.
            width: Math.max(rootQyuiSettingRow.tokens.settingControlWidth, choice.visible ? choice.implicitWidth : 0)
            height: rootQyuiSettingRow.tokens.buttonHeight

            Components.QySwitch {
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                visible: rootQyuiSettingRow.row.type === "bool"
                tokens: rootQyuiSettingRow.tokens
                checked: visible && rootQyuiSettingRow.value === true
                onToggled: rootQyuiSettingRow.valueRequested(!rootQyuiSettingRow.value)
            }

            Components.QyStepper {
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                visible: rootQyuiSettingRow.row.type === "int"
                tokens: rootQyuiSettingRow.tokens
                value: visible ? rootQyuiSettingRow.value : 0
                minimum: rootQyuiSettingRow.minimum
                maximum: rootQyuiSettingRow.row.maximum || 0
                step: rootQyuiSettingRow.row.step || 1
                onStepped: value => rootQyuiSettingRow.valueRequested(value)
            }

            // A whole number like "int", drawn as a track for wide ranges
            // where tapping minus forty times would be a lifestyle.
            Row {
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                visible: rootQyuiSettingRow.row.type === "slider"
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootQyuiSettingRow.tokens.stepperValueWidth + 8
                    horizontalAlignment: Text.AlignRight
                    text: settingSlider.shownValue + (rootQyuiSettingRow.row.unit || "")
                    color: rootQyuiSettingRow.tokens.primaryTextColor
                    font.pixelSize: rootQyuiSettingRow.tokens.bodyPixelSize
                }

                Components.QySlider {
                    id: settingSlider

                    anchors.verticalCenter: parent.verticalCenter
                    width: rootQyuiSettingRow.tokens.settingControlWidth - rootQyuiSettingRow.tokens.stepperValueWidth - 16
                    tokens: rootQyuiSettingRow.tokens
                    value: parent.visible ? rootQyuiSettingRow.value : 0
                    minimum: rootQyuiSettingRow.minimum
                    maximum: rootQyuiSettingRow.row.maximum || 0
                    step: rootQyuiSettingRow.row.step || 1
                    onCommitted: value => rootQyuiSettingRow.valueRequested(value)
                }
            }

            Components.QySegmented {
                id: choice

                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                visible: rootQyuiSettingRow.row.type === "choice"
                tokens: rootQyuiSettingRow.tokens
                options: rootQyuiSettingRow.row.options || []
                current: visible ? rootQyuiSettingRow.value : ""
                onPicked: option => rootQyuiSettingRow.valueRequested(option)
            }
        }
    }
}
