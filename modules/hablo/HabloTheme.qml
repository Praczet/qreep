import QtQuick
import Quickshell

QtObject {
    id: rootHabloTheme

    required property QtObject qreep

    readonly property int panelPadding: 26
    readonly property int sectionSpacing: 18
    readonly property int controlRadius: 14

    // Size and spacing are generous on purpose: this is a spelling game, and
    // cramped letters are the opposite of helping.
    readonly property int wordPixelSize: 44
    readonly property real wordLetterSpacing: 3
    readonly property int wordLineHeight: 62
    readonly property int attemptPixelSize: 20
    readonly property real attemptLetterSpacing: 2
    readonly property int answerSlotHeight: 150
    readonly property int metaPixelSize: 15
    readonly property int pronunciationPixelSize: 17
    readonly property int bodyPixelSize: 18
    readonly property real bodyLetterSpacing: 0.6
    readonly property int bodyMinHeight: 52
    readonly property int headerPixelSize: 14
    readonly property int hintPixelSize: 12

    readonly property int accentKeySize: 40
    readonly property int accentKeyPixelSize: 19
    readonly property int accentKeySpacing: 6
    readonly property int inputLineHeight: 2
    readonly property int languageButtonHeight: 30

    // One life per gallows piece: base, post, beam, rope, head, body, arms, legs.
    readonly property int hangmanLives: 10
    readonly property int remarkAfterMisses: 3
    readonly property int remarkHeight: 22
    readonly property int letterCellWidth: 42
    readonly property int letterCellSpacing: 6
    readonly property real usedKeyOpacity: 0.3

    // "window" (the default) or "page" (full screen); Ctrl+Enter swaps and remembers.
    readonly property string mode: qreep.config.choice("hablo.mode", "window", ["window", "page"])
    readonly property int pageWidth: 1440
    readonly property int pageHeight: 1000
    readonly property int windowWidth: 1240
    readonly property int windowHeight: 860
    // The menu on the left: badge, games, the Carnet, days in a row.
    readonly property int railWidth: 200
    readonly property int railItemHeight: 44
    readonly property int railStreakPixelSize: 52
    readonly property int brandBadgeSize: 44
    readonly property string iconName: "qreep_hablo_icon.svg"
    readonly property string iconPlain: Qt.resolvedUrl("../../assets/orbit/" + iconName)
    readonly property string iconThemed: "file://" + (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/qreep/orbit-icons/" + iconName
    readonly property int brandTitlePixelSize: 18
    readonly property int brandSloganPixelSize: 12
    readonly property int languageBadgeSize: 32
    readonly property int titlePixelSize: 34
    readonly property int titleHeight: 46
    // The word on its own page: look-cover-write and the flashcards.
    readonly property int heroPixelSize: 60
    readonly property int lifeDotSize: 9
    readonly property int arriveDuration: 420
    readonly property int rungDotSize: 9

    // Percent of normal speed. The saved values live in settings.json.
    readonly property int audioDefaultSpeed: 100
    readonly property int audioDefaultSlower: 85
    readonly property int audioMinSpeed: 50
    readonly property int audioMaxSpeed: 150
    readonly property int audioSpeedStep: 5
    readonly property int speedFoldDuration: 180
    readonly property int speedFoldCloseDelay: 700
    readonly property int audioSpeed: qreep.config.int("hablo.audio.speed", audioDefaultSpeed, audioMinSpeed, audioMaxSpeed)
    readonly property int audioSlower: qreep.config.int("hablo.audio.slower", audioDefaultSlower, audioMinSpeed, 95)

    readonly property int puzzleLives: 5
    readonly property int puzzleRemarkAfter: 2
    readonly property int tileHeight: 56
    readonly property int tilePixelSize: 28
    readonly property int tileCharWidth: 20
    readonly property int tilePadding: 34
    readonly property int tileGap: 8
    readonly property int boardGap: 18
    readonly property int tileNumberPixelSize: 11
    readonly property int tileSnapDuration: 130
    readonly property color tileColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.08)

    readonly property int definitionLives: 4
    readonly property int definitionSetLength: 10
    readonly property int optionHeight: 62
    readonly property int optionPixelSize: 17

    // The Carnet: a word list on the left, the selected word on the right.
    readonly property real carnetListShare: 0.56
    readonly property int carnetRowHeight: 36
    readonly property int carnetRowPadding: 10
    readonly property int carnetRowPixelSize: 16
    readonly property int carnetScoreWidth: 34
    readonly property int carnetDueWidth: 76
    readonly property int carnetDotSpacing: 3
    readonly property int carnetPageStep: 10
    readonly property int carnetWordPixelSize: 30
    readonly property int carnetBodyPixelSize: 15
    readonly property int carnetDetailSpacing: 8
    readonly property int carnetFactLabelWidth: 112
    readonly property int carnetMarkWidth: 14
    readonly property int carnetDateWidth: 52
    readonly property int carnetTroubleCount: 3
    // Below this share of exact answers, after two tries, a word counts as hard.
    readonly property real carnetHardRatio: 0.6

    // The Carnet's activity grid: one cell per day, weeks as columns.
    readonly property int activityCell: 13
    readonly property int activityGap: 3
    readonly property int activityCellRadius: 3
    readonly property int activityMaxWeeks: 53
    readonly property int activityDayLabelWidth: 34
    readonly property int activityMonthHeight: 16
    readonly property int activityStatPixelSize: 42
    // Answers in a day for each shade, and how strong each shade is.
    readonly property var activityThresholds: [1, 10, 25, 50]
    readonly property var activityOpacities: [0.3, 0.5, 0.75, 1]
    readonly property color activityEmptyColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.07)

    // Wide enough for Ctrl+Shift+Space in a chip.
    // The Carnet's Bilan.
    readonly property int summaryRowHeight: 24
    readonly property int summaryBarHeight: 6
    readonly property int summaryLabelWidth: 138
    readonly property int summaryValueWidth: 92
    // A word needs this many tries before it can be called one of the worst.
    readonly property int summaryMinAttempts: 2
    readonly property int summaryWorstCount: 5
    readonly property int summaryPieceCount: 12

    // The card at the end of a definition set.
    readonly property int setSummaryWidth: 620
    readonly property int setSummaryWordWidth: 130
    // Solid: the finished set must not show through the words you missed.
    readonly property color summaryCardColor: Qt.rgba(qreep.surfaceContainer.r, qreep.surfaceContainer.g, qreep.surfaceContainer.b, 1)
    readonly property color summaryBackdropColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.7)

    // Understanding.
    readonly property int storyPixelSize: 22
    readonly property real storyLineHeight: 1.25
    readonly property int answerBoxHeight: 170

    readonly property int helpKeyWidth: 150
    readonly property int helpRowSpacing: 7

    readonly property int cardsReturnAfter: 3
    readonly property int cardBackHeight: 180
    readonly property int ratingWidth: 230

    // The stage every scene draws on, in its own units; the panel shows it this
    // many times larger.
    readonly property int sceneWidth: 150
    readonly property int sceneHeight: 130
    readonly property real sceneScale: 2.5

    readonly property int ufoGroundY: 122
    readonly property int ufoBackRowY: 82
    readonly property int ufoFrontRowY: 104
    readonly property int ufoBeamWidth: 28
    readonly property int ufoFlyDuration: 320
    readonly property int ufoBeamDelay: 140
    readonly property int ufoBeamFade: 90
    readonly property int ufoRiseDuration: 620
    readonly property int ufoLapDuration: 380
    readonly property int ufoLeaveDuration: 420
    readonly property int ufoLeaveDistance: 70
    readonly property int ufoHopHeight: 6
    readonly property int ufoHopDuration: 130
    readonly property color cowColor: qreep.on_surface
    readonly property color cowPatchColor: qreep.surface
    readonly property color ufoColor: qreep.primary
    readonly property color ufoDomeColor: qreep.on_surface_variant
    readonly property color ufoLightColor: qreep.warningColor
    readonly property color ufoBeamColor: Qt.rgba(qreep.warningColor.r, qreep.warningColor.g, qreep.warningColor.b, 0.55)

    readonly property real stationFocusDistance: 58
    // Radians either side of the aim line, shared by however many rays exist.
    readonly property real stationSpread: 1.15
    readonly property int stationRayDuration: 300
    readonly property int stationFireDuration: 320
    readonly property int stationBlastDuration: 700
    readonly property int stationRetreatDuration: 650
    readonly property int stationRetreatDistance: 110
    readonly property color stationColor: qreep.surfaceContainerHighest
    readonly property color planetColor: qreep.successColor
    readonly property color rayColor: qreep.warningColor

    // Radians at the last miss; early wobbles are smaller.
    readonly property real doorEggWobble: 0.22
    readonly property int doorPressDuration: 110
    readonly property int doorBuzzDuration: 320
    readonly property int doorWobbleDuration: 90
    readonly property int doorHatchDuration: 420
    readonly property int doorStareDuration: 350
    readonly property int doorLeapDuration: 420
    readonly property int doorLeapHeight: 30
    readonly property int doorKnockDuration: 220
    readonly property int doorMunchDuration: 130
    readonly property int doorMunchCount: 8
    readonly property int doorSlideDuration: 300
    readonly property int doorWalkDuration: 620
    readonly property color doorEggColor: qreep.on_surface_variant
    readonly property color doorCreatureColor: qreep.successColor

    readonly property int sharkPushDuration: 560
    readonly property int sharkRiseDuration: 420
    readonly property int sharkLeapDuration: 900
    readonly property int sharkFinDuration: 2600
    readonly property int sharkSwingDuration: 1500
    // Degrees either way, from dry feet to the last notch.
    readonly property real sharkSwingMin: 3
    readonly property real sharkSwingMax: 11
    readonly property color sharkWaterColor: Qt.rgba(qreep.primaryFixedDim.r, qreep.primaryFixedDim.g, qreep.primaryFixedDim.b, 0.42)
    readonly property color sharkWaterLineColor: qreep.primaryFixedDim
    readonly property color sharkColor: qreep.on_surface_variant
    readonly property color sharkSnowColor: qreep.on_surface
    readonly property color sharkInkColor: qreep.surface
    readonly property color sharkLedgeColor: qreep.surfaceContainerHighest
    readonly property color sharkFriendColor: qreep.warningColor

    readonly property int gallowsWidth: 112
    readonly property int gallowsLineWidth: 3
    readonly property int gallowsEyeLineWidth: 2
    readonly property real swingAngle: 9
    readonly property int swingDuration: 520

    // Handwriting lines for the easy level, measured from the top of a letter
    // cell. These fit wordPixelSize 44; change them together.
    readonly property int letterCellHeight: 72
    readonly property int guideAscender: 18
    readonly property int guideXHeight: 28
    readonly property int guideBaseline: 52
    readonly property int guideDescender: 63
    readonly property int underlineY: 62
    readonly property int guideLineHeight: 1
    readonly property color guideColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.5)
    // A quiet surface behind a block that belongs together: the word and its clues,
    // or the scene. Lighter than the panel, never a heavy box.
    // On the page a card lies on the wallpaper and needs a body of its own.
    readonly property color cardColor: mode === "page" ? Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62) : Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.045)
    readonly property color cardBorderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.08)
    readonly property int cardRadius: 24
    readonly property int cardPadding: 20
    readonly property color levelActiveColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.18)

    // More than 50% opaque for the qreep-blurred- Hyprland rule.
    readonly property real panelOpacity: 0.82
    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, panelOpacity)
    readonly property color hoverColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.14)
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.42)
    // The scene's own patch of night, whatever the theme.
    readonly property color stageColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.45)
    readonly property color accentColor: qreep.primary
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.12)
    readonly property color correctColor: qreep.successColor
    readonly property color nearColor: qreep.warningColor
    readonly property color wrongColor: qreep.error
}
