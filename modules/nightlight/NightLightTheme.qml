import QtQuick

QtObject {
    id: rootNightLightTheme

    required property QtObject qreep

    // Temperatures. 6500 K is "no filter"; hyprsunset itself starts at 6000.
    readonly property int neutralKelvin: 6500
    readonly property int minKelvin: 2500
    readonly property int stepKelvin: 250
    // Cool to warm; presetOrder is the order the popup, Orbit and KIP use.
    readonly property var presets: ({
            soft: 5000,
            warm: 4000,
            night: 3000
        })
    readonly property var presetOrder: ["soft", "warm", "night"]

    // Bar pill: a moon whose colour warms with the temperature, struck
    // through while off. No number on the bar; the colour is enough.
    readonly property string icon: "󰖔"
    readonly property int iconPixelSize: 24
    readonly property int offStrikeWidth: 2
    readonly property int offStrikeGap: 1
    readonly property int contentSpacing: 6
    readonly property color coolColor: qreep.on_surface
    // Candlelight amber. A literal on purpose: the palette has no "warm".
    readonly property color warmColor: "#ffb36b"
    readonly property color textColor: qreep.on_surface
    // Moon and strike while off: present, but clearly asleep.
    readonly property color offColor: qreep.on_surface_variant
    readonly property int ackDuration: 260

    // Hover card on the bar pill.
    readonly property int tooltipWidth: 320
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipTextColor: qreep.on_surface
    readonly property color tooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color tooltipTrackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)

    // Popup under the pill: switch, then the presets while on.
    readonly property int popupWidth: 250
    readonly property int popupPadding: 14
    readonly property int popupRadius: 14
    readonly property int popupTopOffset: 10
    readonly property int popupRowSpacing: 6
    readonly property int popupRowHeight: 36
    readonly property int popupRowRadius: 8
    readonly property int popupRowPadding: 10
    readonly property int popupSwatchSize: 12
    readonly property int popupTitlePixelSize: 14
    readonly property int popupBodyPixelSize: 13
    readonly property int popupMetaPixelSize: 11
    readonly property string popupMarkIcon: "󰗠"
    readonly property int popupMarkPixelSize: 18
    readonly property color popupAccentColor: qreep.primary
    readonly property color popupSelectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.2)

    // 0 at neutral, 1 at minKelvin: how far toward warmColor the moon goes.
    function warmth(kelvin) {
        return Math.max(0, Math.min(1, (neutralKelvin - kelvin) / (neutralKelvin - minKelvin)));
    }

    function tint(kelvin) {
        const t = warmth(kelvin);

        return Qt.rgba(coolColor.r + (warmColor.r - coolColor.r) * t, coolColor.g + (warmColor.g - coolColor.g) * t, coolColor.b + (warmColor.b - coolColor.b) * t, 1);
    }
}
