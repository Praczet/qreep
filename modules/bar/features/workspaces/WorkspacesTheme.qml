import QtQuick

QtObject {
    id: rootWorkspacesTheme

    required property QtObject qreep

    // Defaults; settings.json overrides them, usually through QyUI.
    readonly property bool showEmptyWorkspaces: qreep.config.bool("bar.workspaces.showEmpty", false)
    readonly property bool showNamedWorkspaces: qreep.config.bool("bar.workspaces.showNamed", true)
    readonly property bool showSpecialWorkspaces: qreep.config.bool("bar.workspaces.showSpecial", true)
    readonly property string indicatorMode: qreep.config.choice("bar.workspaces.indicators", "apps", ["apps", "none"])
    readonly property int normalWorkspaceStart: qreep.config.int("bar.workspaces.first", 1, 1, 99)
    readonly property int normalWorkspaceEnd: qreep.config.int("bar.workspaces.last", Math.max(10, normalWorkspaceStart), normalWorkspaceStart, 99)
    readonly property bool useHyprlandEvents: true
    readonly property int refreshInterval: 10000
    readonly property int eventRefreshDelay: 60
    readonly property int titleRefreshDelay: 500
    readonly property int refreshAfterDispatchDelay: 120
    readonly property color backgroundColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, opacity)
    readonly property color borderColor: qreep.outline
    readonly property real opacity: 0.82
    readonly property real activeOpacity: 1
    readonly property real inactiveOpacity: 0.42
    readonly property real emptyOpacity: 0.16
    readonly property real hoverOpacity: 1
    readonly property real hoverScale: 1.18
    readonly property real inactiveBackgroundOpacity: 0.18
    readonly property real emptyBackgroundOpacity: 0.08
    readonly property real hoverBackgroundOpacity: 0.36
    readonly property real specialActiveBackgroundOpacity: 0.18
    readonly property real specialActiveBorderOpacity: 0.9
    readonly property int specialActiveBorderWidth: 2
    readonly property int hoverAnimationDuration: 120
    readonly property int itemHeight: 34
    readonly property int itemMinWidth: 34
    readonly property int itemHorizontalPadding: 16
    readonly property int itemRadius: 11
    readonly property int itemSpacing: 4
    readonly property int contentSpacing: 6
    readonly property int numberTextPixelSize: 14
    readonly property int specialTextPixelSize: 13
    readonly property int countTextPixelSize: 11
    readonly property int dotSize: 4
    readonly property int maxDots: 4
    readonly property int appIconSlotSize: 30
    readonly property int appIconSize: 27
    readonly property int appIconSpacing: 3
    readonly property real appIconHoverScale: 1.2
    readonly property real activeAppIconOpacity: 0.92
    readonly property real inactiveAppIconOpacity: 0.78
    readonly property real appIconColorization: 1
    readonly property real appIconBrightness: 0.9
    readonly property real appIconContrast: 0.7
    readonly property color activeAppIconColor: qreep.surface
    readonly property color inactiveAppIconColor: qreep.surface
    readonly property int appBadgeMinSize: 13
    readonly property int appBadgeHorizontalPadding: 4
    readonly property int appBadgeTextPixelSize: 8
    readonly property int appBadgeBorderWidth: 1
    readonly property int attentionDotSize: 17
    readonly property int attentionDotBorderWidth: 2
    readonly property int attentionDotOffset: 4
    readonly property int attentionDotTextPixelSize: 11
    readonly property int attentionBorderWidth: 2
    readonly property real attentionBackgroundOpacity: 0.38
    readonly property color attentionWarningColor: qreep.warningColor
    readonly property color attentionErrorColor: qreep.error
    readonly property int tooltipWidth: 360

    // Hover card: the workspace's windows drawn where they are, then listed.
    readonly property int cardWidth: 400
    readonly property int cardMapMinHeight: 70
    readonly property int cardMapMaxHeight: 220
    readonly property int cardMapIconSize: 22
    readonly property int cardListShown: 6
    readonly property int cardNumberPixelSize: 24
    readonly property int cardBodyPixelSize: 13
    readonly property int cardSmallPixelSize: 11
    readonly property color cardTextColor: qreep.on_surface
    readonly property color cardDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color cardFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.3)
    readonly property color cardScreenColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.04)
    readonly property color cardWindowColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.09)
    readonly property color cardAccentColor: qreep.primary
    readonly property int tooltipRowHeight: 34
    readonly property int tooltipIconSize: 20
    readonly property int tooltipRowRadius: 7
    readonly property int tooltipRowSpacing: 4
    readonly property int tooltipContentSpacing: 10
    readonly property int tooltipTitlePixelSize: 13
    readonly property int tooltipWindowPixelSize: 12
    readonly property int tooltipMaxWindows: qreep.config.int("bar.workspaces.popupWindows", 8, 1, 30)
}
