import QtQuick

QtObject {
    id: rootNotificationTheme

    required property QtObject qreep

    readonly property int animationDuration: 150
    // Do-not-disturb bar pill: a muted bell and the count held back.
    readonly property string dndIcon: "󰂛"
    readonly property int dndIconPixelSize: 24
    readonly property int dndTextPixelSize: 14
    readonly property int dndContentSpacing: 6
    readonly property int dndAckDuration: 260
    readonly property color dndIconColor: qreep.tertiary
    readonly property color dndTextColor: qreep.on_surface
    // Its hover card.
    readonly property int dndTooltipWidth: 300
    readonly property int dndTooltipNumberPixelSize: 26
    readonly property int dndTooltipBodyPixelSize: 13
    readonly property int dndTooltipSmallPixelSize: 11
    readonly property color dndTooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color dndTooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property int popupEnterDuration: 190
    readonly property int popupExitDuration: 130
    readonly property int popupCardEnterOffset: 28
    readonly property int popupCardExitOffset: 18
    readonly property int maxPopupItems: 4
    readonly property int popupTimeout: 5200
    readonly property int popupWidth: 360
    readonly property int popupTopMargin: 80
    readonly property int popupRightMargin: 12
    readonly property int centerWidth: 440
    readonly property int centerMargin: 12
    readonly property int centerTopMargin: 80
    readonly property int panelPadding: 12
    readonly property int panelRadius: 8
    readonly property int cardPadding: 10
    readonly property int groupPadding: 8
    readonly property int cardRadius: 7
    readonly property int cardGap: 8
    readonly property int contentGap: 8
    readonly property int sectionGap: 12
    readonly property int headerHeight: 42
    readonly property int iconSize: 30
    readonly property int appIconSize: 54
    readonly property int appImagePreviewSize: 74
    readonly property int colorPickerIconSize: 42
    readonly property int colorBadgeWidth: 132
    readonly property int colorBadgeHeight: 48
    readonly property int foldButtonSize: 20
    readonly property int groupClearButtonSize: 20
    readonly property int closeButtonSize: 22
    readonly property int actionHeight: 24
    readonly property int imagePreviewHeight: 112
    readonly property int cardBorderWidth: 1
    readonly property int headingPixelSize: 18
    readonly property int titlePixelSize: 13
    readonly property int bodyPixelSize: 11
    readonly property int metaPixelSize: 10
    readonly property int closePixelSize: 13
    // nf-md-content_copy and nf-md-check, written as escapes so an editor
    // cannot quietly eat a private-use glyph.
    readonly property string copyIcon: "󰆏"
    readonly property string copiedIcon: "󰄬"
    readonly property int copyIconPixelSize: 14
    readonly property int copyFeedbackDuration: 1200
    // Same side as the cards. Bottom-center is a long walk on a 5120px monitor.
    readonly property string copyOsdPosition: "bottom-right"

    // "default" is what clicking the card runs. Chrome adds "settings", which
    // only opens its site notification settings, on every web app message.
    readonly property var hiddenActionIdentifiers: ["default", "settings"]

    // Where clicking a card goes. First match wins. Each match is compared with
    // the app name and desktop entry; for Chrome, also the first body line,
    // which should name the site, because every web app is "Google Chrome".
    readonly property var appWindows: [
        { matches: ["slack"], windowClass: "slack" },
        { matches: ["nheko"], windowClass: "nheko" },
        { matches: ["teams.microsoft", "microsoft teams"], windowClass: "chrome-ompifgpmddkgmclendfeacglnodjjndh-Default" },
        { matches: ["whatsapp"], windowClass: "chrome-hnpfjngllnobngcgfapefoaidbinmjnm-Default" }
    ]

    readonly property color overlayColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.42)
    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.22)
    readonly property color cardColor: Qt.rgba(qreep.surfaceContainer.r, qreep.surfaceContainer.g, qreep.surfaceContainer.b, 0.58)
    readonly property color cardHoverColor: Qt.rgba(qreep.surfaceContainerHigh.r, qreep.surfaceContainerHigh.g, qreep.surfaceContainerHigh.b, 0.94)
    readonly property color groupColor: Qt.rgba(qreep.surfaceContainerLow.r, qreep.surfaceContainerLow.g, qreep.surfaceContainerLow.b, 0.72)
    readonly property color controlColor: Qt.rgba(qreep.surfaceContainerHighest.r, qreep.surfaceContainerHighest.g, qreep.surfaceContainerHighest.b, 0.72)
    readonly property color selectedControlColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.2)
    readonly property color actionColor: Qt.rgba(qreep.surfaceContainerHighest.r, qreep.surfaceContainerHighest.g, qreep.surfaceContainerHighest.b, 0.56)
    readonly property color actionHoverColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.18)
    readonly property color closeButtonHoverColor: Qt.rgba(qreep.error.r, qreep.error.g, qreep.error.b, 0.18)
    readonly property color borderColor: Qt.rgba(qreep.outline.r, qreep.outline.g, qreep.outline.b, 0.72)
    readonly property color selectedBorderColor: qreep.primary
    readonly property color criticalBorderColor: qreep.error
    readonly property color criticalTextColor: qreep.error
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: qreep.on_surface_variant
}
