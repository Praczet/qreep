import QtQuick
import Quickshell

PopupWindow {
    id: rootSharedTooltip

    required property QtObject theme

    property Item anchorItem
    property Item pendingAnchorItem
    property string title
    property string content
    property string style: "normal"
    property string pendingTitle
    property string pendingContent
    property string pendingStyle: "normal"
    // What wants attention, above the ordinary content: [{ level, title, message, file }].
    property var alerts: []
    property var pendingAlerts: []
    // A pill with more to show than text passes a Component. It replaces title and content.
    property Component body: null
    property Component pendingBody: null
    readonly property bool hasError: alerts.some(alert => alert.level === "error")
    // The body pops past its size for a moment. Without room for that, its edges get cut.
    readonly property real popRoom: Math.max(1, rootSharedTooltip.theme.modules.bar.tooltip.popScale)
    readonly property real bodyWidth: Math.max(rootSharedTooltip.theme.modules.bar.tooltip.minimumWidth, tooltipLayout.implicitWidth + rootSharedTooltip.theme.modules.bar.tooltip.horizontalPadding * 2)
    readonly property real bodyHeight: tooltipLayout.implicitHeight + rootSharedTooltip.theme.modules.bar.tooltip.verticalPadding * 2

    function wrappedWidth(text) {
        return Math.min(rootSharedTooltip.theme.modules.bar.tooltip.maximumTextWidth, Math.ceil(text.implicitWidth));
    }

    anchor {
        item: rootSharedTooltip.anchorItem
        rect.x: rootSharedTooltip.anchorItem ? rootSharedTooltip.anchorItem.width / 2 - rootSharedTooltip.width / 2 : 0
        rect.y: rootSharedTooltip.anchorItem ? rootSharedTooltip.theme.modules.bar.popupY(rootSharedTooltip.anchorItem.height, rootSharedTooltip.bodyHeight, rootSharedTooltip.theme.modules.bar.tooltip.offsetY) - (rootSharedTooltip.height - rootSharedTooltip.bodyHeight) / 2 : 0
    }

    implicitWidth: Math.ceil(bodyWidth * popRoom)
    implicitHeight: Math.ceil(bodyHeight * popRoom)
    color: "transparent"
    grabFocus: false
    // The spare room overlaps the bar; it must not steal the pointer from it.
    mask: Region {
        item: tooltipBody
    }

    function showFor(anchorItem, title, content, style, alerts, body) {
        hideTimer.stop()
        hideAnimation.stop()

        pendingAnchorItem = anchorItem
        pendingTitle = title
        pendingContent = content
        pendingStyle = style || "normal"
        pendingAlerts = alerts || []
        pendingBody = body || null

        if (visible) {
            applyPendingRequest(false)
            tooltipBody.scale = 1
            return
        }

        showTimer.restart()
    }

    function hideLater() {
        showTimer.stop()

        if (visible)
            hideTimer.restart()
    }

    function applyPendingRequest(animate) {
        anchorItem = pendingAnchorItem
        title = pendingTitle
        content = pendingContent
        style = pendingStyle
        alerts = pendingAlerts
        body = pendingBody
        visible = true

        if (animate)
            showAnimation.restart()
        else
            tooltipBody.scale = 1
    }

    Rectangle {
        id: tooltipBody

        anchors.centerIn: parent
        width: rootSharedTooltip.bodyWidth
        height: rootSharedTooltip.bodyHeight
        transformOrigin: Item.Center
        scale: 0
        radius: rootSharedTooltip.theme.modules.bar.tooltip.radius
        color: rootSharedTooltip.theme.modules.bar.tooltip.backgroundColor
        border.width: rootSharedTooltip.theme.modules.bar.tooltip.borderWidth
        border.color: rootSharedTooltip.hasError ? rootSharedTooltip.theme.modules.bar.tooltip.alertErrorColor : rootSharedTooltip.style === "warning" ? rootSharedTooltip.theme.modules.bar.tooltip.warningBorderColor : rootSharedTooltip.theme.modules.bar.tooltip.borderColor

        Column {
            id: tooltipLayout

            x: rootSharedTooltip.theme.modules.bar.tooltip.horizontalPadding
            y: rootSharedTooltip.theme.modules.bar.tooltip.verticalPadding
            spacing: rootSharedTooltip.theme.modules.bar.tooltip.spacing

            Text {
                id: tooltipTitle

                visible: text.length > 0 && !rootSharedTooltip.body
                text: rootSharedTooltip.title
                color: rootSharedTooltip.theme.modules.bar.tooltip.titleTextColor
                font.pixelSize: rootSharedTooltip.theme.modules.bar.tooltip.titlePixelSize
                font.weight: Font.DemiBold
            }

            Column {
                visible: rootSharedTooltip.alerts.length > 0
                topPadding: rootSharedTooltip.theme.modules.bar.tooltip.alertSpacing / 2
                bottomPadding: rootSharedTooltip.theme.modules.bar.tooltip.alertSpacing / 2
                spacing: rootSharedTooltip.theme.modules.bar.tooltip.alertSpacing

                Repeater {
                    model: rootSharedTooltip.alerts

                    delegate: Row {
                        id: alertItem

                        required property var modelData

                        spacing: rootSharedTooltip.theme.modules.bar.tooltip.alertTextGap

                        Rectangle {
                            width: rootSharedTooltip.theme.modules.bar.tooltip.alertBarWidth
                            height: alertText.height
                            radius: width / 2
                            color: alertItem.modelData.level === "error" ? rootSharedTooltip.theme.modules.bar.tooltip.alertErrorColor : rootSharedTooltip.theme.modules.bar.tooltip.alertWarningColor
                        }

                        Column {
                            id: alertText

                            Text {
                                visible: text.length > 0
                                text: alertItem.modelData.title
                                textFormat: Text.PlainText
                                color: alertItem.modelData.level === "error" ? rootSharedTooltip.theme.modules.bar.tooltip.alertErrorColor : rootSharedTooltip.theme.modules.bar.tooltip.alertWarningColor
                                font.pixelSize: rootSharedTooltip.theme.modules.bar.tooltip.contentPixelSize
                                font.weight: Font.Bold
                            }

                            Text {
                                visible: text.length > 0
                                width: alertMeasure.width
                                text: alertItem.modelData.message
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                color: rootSharedTooltip.theme.modules.bar.tooltip.titleTextColor
                                font.pixelSize: rootSharedTooltip.theme.modules.bar.tooltip.contentPixelSize

                                // A wrapping Text takes its width from outside, so ask an unwrapped twin.
                                Text {
                                    id: alertMeasure

                                    visible: false
                                    width: rootSharedTooltip.wrappedWidth(alertMeasure)
                                    text: parent.text
                                    textFormat: Text.PlainText
                                    font: parent.font
                                }
                            }

                            Text {
                                visible: text.length > 0
                                width: Math.min(implicitWidth, rootSharedTooltip.theme.modules.bar.tooltip.maximumTextWidth)
                                text: alertItem.modelData.file
                                textFormat: Text.PlainText
                                elide: Text.ElideLeft
                                color: rootSharedTooltip.theme.modules.bar.tooltip.contentTextColor
                                opacity: rootSharedTooltip.theme.modules.bar.tooltip.alertFileOpacity
                                font.family: "monospace"
                                font.pixelSize: rootSharedTooltip.theme.modules.bar.tooltip.contentPixelSize
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: rootSharedTooltip.alerts.length > 0 && tooltipText.text.length > 0
                width: tooltipLayout.width
                height: 1
                color: rootSharedTooltip.theme.modules.bar.tooltip.contentTextColor
                opacity: rootSharedTooltip.theme.modules.bar.tooltip.dividerOpacity
            }

            Text {
                id: tooltipText

                visible: !rootSharedTooltip.body
                text: rootSharedTooltip.content
                color: rootSharedTooltip.theme.modules.bar.tooltip.contentTextColor
                font.pixelSize: rootSharedTooltip.theme.modules.bar.tooltip.contentPixelSize
                lineHeight: rootSharedTooltip.theme.modules.bar.tooltip.contentLineHeight
            }

            Loader {
                active: rootSharedTooltip.visible
                visible: item !== null
                sourceComponent: rootSharedTooltip.body
            }
        }
    }

    Timer {
        id: showTimer

        interval: rootSharedTooltip.theme.modules.bar.tooltip.showDelay
        repeat: false
        onTriggered: rootSharedTooltip.applyPendingRequest(true)
    }

    Timer {
        id: hideTimer

        interval: rootSharedTooltip.theme.modules.bar.tooltip.hideDelay
        repeat: false
        onTriggered: hideAnimation.restart()
    }

    SequentialAnimation {
        id: showAnimation

        NumberAnimation {
            target: tooltipBody
            property: "scale"
            from: 0
            to: rootSharedTooltip.theme.modules.bar.tooltip.popScale
            duration: rootSharedTooltip.theme.modules.bar.tooltip.showOutDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: tooltipBody
            property: "scale"
            from: rootSharedTooltip.theme.modules.bar.tooltip.popScale
            to: 1
            duration: rootSharedTooltip.theme.modules.bar.tooltip.showSettleDuration
            easing.type: Easing.InOutCubic
        }
    }

    SequentialAnimation {
        id: hideAnimation

        NumberAnimation {
            target: tooltipBody
            property: "scale"
            from: 1
            to: rootSharedTooltip.theme.modules.bar.tooltip.popScale
            duration: rootSharedTooltip.theme.modules.bar.tooltip.hideOutDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: tooltipBody
            property: "scale"
            from: rootSharedTooltip.theme.modules.bar.tooltip.popScale
            to: 0
            duration: rootSharedTooltip.theme.modules.bar.tooltip.hideInDuration
            easing.type: Easing.InCubic
        }

        ScriptAction {
            script: rootSharedTooltip.visible = false
        }
    }
}
