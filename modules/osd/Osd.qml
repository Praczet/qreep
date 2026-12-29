import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: rootOsd

    required property QtObject theme

    property string icon
    property string title
    property string message
    // The media keys' track, or null for a normal message. See OsdPlayerCard.
    property var track: null
    // Volume, microphone or brightness, or null. See OsdLevelCard.
    property var level: null
    readonly property bool hasCard: track !== null || level !== null
    property bool active: false
    property string position: theme.modules.osd.defaultPosition
    property string messageSize: theme.modules.osd.defaultSize
    readonly property real sizeScale: theme.modules.osd.sizeScales[messageSize]
    // Explicit iconSize and maxWidth are exact px; 0 means the theme default, scaled by size.
    property int iconSize: 0
    property int maxWidth: 0
    property real progress: -1
    // Offset from the chosen position in px: positive x moves right, positive y moves down.
    property real deltaX: 0
    property real deltaY: 0
    readonly property string normalizedPosition: normalizePosition(position)
    readonly property bool isBottomPosition: normalizedPosition.indexOf("bottom") === 0
    readonly property bool isMiddlePosition: normalizedPosition.indexOf("middle") === 0
    // Middle rows and vertical deltas need the whole screen height; the mask keeps clicks passing through.
    readonly property bool needsFullHeight: isMiddlePosition || deltaY !== 0
    readonly property bool isLeftPosition: normalizedPosition.indexOf("left") !== -1
    readonly property bool isRightPosition: normalizedPosition.indexOf("right") !== -1
    readonly property bool hasIcon: icon.length > 0
    readonly property bool hasTitle: title.length > 0
    readonly property bool hasProgress: progress >= 0
    readonly property real clampedProgress: Math.max(0, Math.min(1, progress))
    readonly property int activeIconSize: hasProgress ? scaled(theme.modules.osd.progressIconSize) : iconSize > 0 ? iconSize : scaled(theme.modules.osd.iconSize)
    readonly property int horizontalPadding: scaled(theme.modules.osd.horizontalPadding)
    readonly property int contentSpacing: scaled(theme.modules.osd.contentSpacing)
    readonly property int maxCardWidth: Math.min(maxWidth > 0 ? maxWidth : scaled(theme.modules.osd.maxWidth), width - theme.modules.osd.screenPadding * 2)
    readonly property int maxTextWidth: Math.max(1, maxCardWidth - horizontalPadding * 2 - (hasIcon ? activeIconSize + contentSpacing : 0))

    OsdService {
        id: osdService

        theme: rootOsd.theme

        onMessageRequested: (message, durationMs, position, title, icon, iconSize, progress, delta, size, maxWidth) => rootOsd.showMessage(message, durationMs, position, title, icon, iconSize, progress, delta, size, maxWidth)
        onPlayerRequested: track => {
            rootOsd.showCard(track, null);
        }
        onLevelRequested: level => rootOsd.showCard(null, level)
        onPlayerChanged: track => {
            if (rootOsd.active && rootOsd.track)
                rootOsd.track = track;
        }
        onHideRequested: rootOsd.hideMessage()
    }

    function scaled(value) {
        return Math.round(value * sizeScale);
    }

    function normalizeSize(size) {
        const requestedSize = String(size || "").toLowerCase();

        return Object.keys(rootOsd.theme.modules.osd.sizeScales).indexOf(requestedSize) >= 0 ? requestedSize : rootOsd.theme.modules.osd.defaultSize;
    }

    function normalizePosition(position) {
        const requestedPosition = String(position || rootOsd.theme.modules.osd.defaultPosition).toLowerCase();
        const allowedPositions = ["top", "top-left", "top-right", "middle", "middle-left", "middle-right", "bottom", "bottom-left", "bottom-right"];

        return allowedPositions.indexOf(requestedPosition) >= 0 ? requestedPosition : rootOsd.theme.modules.osd.defaultPosition;
    }

    function parseDelta(value) {
        const parsed = Number(value);

        return Number.isFinite(parsed) ? parsed : 0;
    }

    function clampToScreen(value, cardSize, screenSize) {
        return Math.max(0, Math.min(value, screenSize - cardSize));
    }

    function showMessage(message, durationMs, position, title, icon, iconSize, progress, delta, size, maxWidth) {
        const parsedDuration = Number(durationMs);
        const parsedIconSize = Number(iconSize);
        const parsedMaxWidth = Number(maxWidth);
        const parsedProgress = Number(progress);

        rootOsd.track = null;
        rootOsd.level = null;
        rootOsd.icon = icon || "";
        rootOsd.title = title || "";
        rootOsd.message = message;
        rootOsd.position = normalizePosition(position);
        rootOsd.deltaX = parseDelta(delta?.x);
        rootOsd.deltaY = parseDelta(delta?.y);
        rootOsd.active = true;
        rootOsd.iconSize = Number.isFinite(parsedIconSize) && parsedIconSize > 0 ? parsedIconSize : 0;
        rootOsd.maxWidth = Number.isFinite(parsedMaxWidth) && parsedMaxWidth > 0 ? parsedMaxWidth : 0;
        rootOsd.messageSize = normalizeSize(size);
        rootOsd.progress = Number.isFinite(parsedProgress) ? parsedProgress : -1;
        hideTimer.interval = Number.isFinite(parsedDuration) && parsedDuration > 0 ? parsedDuration : rootOsd.theme.modules.osd.defaultDuration;
        hideTimer.restart();
    }

    // Keeps the card that is up when the same key comes again, so its bar can glide.
    function showCard(track, level) {
        rootOsd.track = track;
        rootOsd.level = level;
        rootOsd.position = rootOsd.theme.modules.osd.defaultPosition;
        rootOsd.deltaX = 0;
        rootOsd.deltaY = 0;
        rootOsd.active = true;
        hideTimer.interval = rootOsd.theme.modules.osd.defaultDuration;
        hideTimer.restart();
    }

    function hideMessage() {
        hideTimer.stop();
        active = false;
    }

    anchors {
        top: !rootOsd.isBottomPosition || rootOsd.needsFullHeight
        bottom: rootOsd.isBottomPosition || rootOsd.needsFullHeight
        left: true
        right: true
    }

    implicitHeight: Math.max(osdCard.height + rootOsd.theme.modules.osd.topMargin * 2, rootOsd.theme.modules.osd.panelHeight)
    visible: active
    color: "transparent"
    mask: Region {
        item: osdCard
    }

    WlrLayershell.namespace: "qreep-popup-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.exclusiveZone: 0

    Rectangle {
        id: osdCard

        width: rootOsd.hasCard ? cardLoader.width : rootOsd.hasProgress ? Math.min(rootOsd.scaled(rootOsd.theme.modules.osd.progressCardWidth), rootOsd.width - rootOsd.theme.modules.osd.screenPadding * 2) : Math.min(osdContent.implicitWidth + rootOsd.horizontalPadding * 2, rootOsd.maxCardWidth)
        height: rootOsd.hasCard ? cardLoader.height : osdLayout.implicitHeight + rootOsd.scaled(rootOsd.theme.modules.osd.verticalPadding) * 2
        x: rootOsd.clampToScreen(baseX + rootOsd.deltaX, width, rootOsd.width)
        y: rootOsd.clampToScreen(baseY + rootOsd.deltaY, height, rootOsd.height)

        readonly property real baseX: {
            if (rootOsd.isLeftPosition)
                return rootOsd.theme.modules.osd.screenPadding;

            if (rootOsd.isRightPosition)
                return rootOsd.width - width - rootOsd.theme.modules.osd.screenPadding;

            return (rootOsd.width - width) / 2;
        }
        readonly property real baseY: {
            if (rootOsd.isMiddlePosition)
                return (rootOsd.height - height) / 2;

            return rootOsd.isBottomPosition ? rootOsd.height - height - rootOsd.theme.modules.osd.topMargin : rootOsd.theme.modules.osd.topMargin;
        }

        radius: rootOsd.hasCard ? rootOsd.theme.modules.osd.playerRadius : rootOsd.theme.modules.osd.radius
        color: rootOsd.theme.modules.osd.backgroundColor
        border.width: rootOsd.theme.modules.osd.borderWidth
        border.color: rootOsd.hasCard ? rootOsd.theme.modules.osd.playerRimColor : rootOsd.theme.modules.osd.borderColor

        Loader {
            id: cardLoader

            active: rootOsd.hasCard
            sourceComponent: rootOsd.track ? playerCard : levelCard
        }

        Component {
            id: playerCard

            OsdPlayerCard {
                theme: rootOsd.theme
                track: rootOsd.track || ({})
                maxWidth: Math.min(rootOsd.theme.modules.osd.playerMaxWidth, rootOsd.width - rootOsd.theme.modules.osd.screenPadding * 2)
            }
        }

        Component {
            id: levelCard

            OsdLevelCard {
                theme: rootOsd.theme
                level: rootOsd.level || ({})
            }
        }

        Column {
            id: osdLayout

            visible: !rootOsd.hasCard
            anchors.centerIn: parent
            width: parent.width - rootOsd.horizontalPadding * 2
            spacing: rootOsd.hasProgress ? rootOsd.scaled(rootOsd.theme.modules.osd.progressSpacing) : 0

            Row {
                id: osdContent

                width: rootOsd.hasProgress ? parent.width : implicitWidth
                height: Math.max(rootOsd.hasIcon ? rootOsd.activeIconSize : 0, osdTextLayout.implicitHeight)
                spacing: rootOsd.contentSpacing

                Item {
                    width: rootOsd.activeIconSize
                    height: rootOsd.activeIconSize
                    implicitWidth: width
                    implicitHeight: height
                    anchors.verticalCenter: parent.verticalCenter
                    visible: rootOsd.hasIcon

                    IconImage {
                        id: osdIcon

                        anchors.fill: parent
                        source: rootOsd.hasIcon ? Quickshell.iconPath(rootOsd.icon, rootOsd.icon) : ""
                        visible: false
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: osdIcon
                        colorization: rootOsd.theme.modules.osd.iconColorization
                        brightness: rootOsd.theme.modules.osd.iconBrightness
                        colorizationColor: rootOsd.theme.modules.osd.iconColor
                    }
                }

                Column {
                    id: osdTextLayout

                    width: Math.min(implicitWidth, rootOsd.maxTextWidth)
                    spacing: rootOsd.scaled(rootOsd.theme.modules.osd.textSpacing)
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: osdTitle

                        width: rootOsd.hasProgress ? implicitWidth : Math.min(implicitWidth, rootOsd.maxTextWidth)
                        visible: rootOsd.hasTitle
                        text: rootOsd.title
                        color: rootOsd.theme.modules.osd.primaryTextColor
                        font.pixelSize: rootOsd.scaled(rootOsd.hasProgress ? rootOsd.theme.modules.osd.progressTitleTextPixelSize : rootOsd.theme.modules.osd.titleTextPixelSize)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        id: osdMessage

                        width: rootOsd.hasProgress ? implicitWidth : Math.min(implicitWidth, rootOsd.maxTextWidth)
                        text: rootOsd.message
                        color: rootOsd.hasTitle ? rootOsd.theme.modules.osd.secondaryTextColor : rootOsd.theme.modules.osd.primaryTextColor
                        font.pixelSize: rootOsd.scaled(rootOsd.hasProgress ? rootOsd.theme.modules.osd.progressMessageTextPixelSize : rootOsd.theme.modules.osd.messageTextPixelSize)
                        font.weight: rootOsd.hasTitle ? Font.Normal : Font.DemiBold
                        wrapMode: Text.Wrap
                        horizontalAlignment: rootOsd.hasProgress ? Text.AlignHCenter : Text.AlignLeft
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: rootOsd.scaled(rootOsd.theme.modules.osd.progressHeight)
                visible: rootOsd.hasProgress
                radius: height / 2
                color: rootOsd.theme.modules.osd.borderColor

                Rectangle {
                    width: parent.width * rootOsd.clampedProgress
                    height: parent.height
                    radius: parent.radius
                    color: rootOsd.theme.modules.osd.primaryTextColor
                }
            }
        }
    }

    Timer {
        id: hideTimer

        repeat: false
        onTriggered: rootOsd.active = false
    }
}
