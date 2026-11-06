import QtQuick

QtObject {
    id: rootNightLightTheme

    required property QtObject qreep

    // Temperatures. 6500 K is "no filter"; hyprsunset itself starts at 6000.
    readonly property int neutralKelvin: 6500
    readonly property int minKelvin: 2500
    readonly property int stepKelvin: 250
    // Order is the order Orbit and KIP show them in.
    readonly property var presets: ({
            candle: 3000,
            warm: 4000,
            soft: 5000
        })

    // Bar pill: a moon whose colour warms with the temperature.
    readonly property string icon: "󰖔"
    readonly property int iconPixelSize: 24
    readonly property int textPixelSize: 14
    readonly property int contentSpacing: 6
    readonly property color coolColor: qreep.on_surface
    // Candlelight amber. A literal on purpose: the palette has no "warm".
    readonly property color warmColor: "#ffb36b"
    readonly property color textColor: qreep.on_surface
    // Moon and label while off: present, but clearly asleep.
    readonly property color offColor: qreep.on_surface_variant
    readonly property int ackDuration: 260

    // 0 at neutral, 1 at minKelvin: how far toward warmColor the moon goes.
    function warmth(kelvin) {
        return Math.max(0, Math.min(1, (neutralKelvin - kelvin) / (neutralKelvin - minKelvin)));
    }

    function tint(kelvin) {
        const t = warmth(kelvin);

        return Qt.rgba(coolColor.r + (warmColor.r - coolColor.r) * t, coolColor.g + (warmColor.g - coolColor.g) * t, coolColor.b + (warmColor.b - coolColor.b) * t, 1);
    }
}
