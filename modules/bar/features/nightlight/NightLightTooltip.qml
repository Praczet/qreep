import QtQuick

// The night light pill's hover card: the temperature, tinted the way the moon is; a
// scale from neutral to the warmest allowed, with the presets marked on it and a dot
// where the screen is now; then the two gestures.
Column {
    id: rootNightLightTooltip

    required property QtObject nt
    required property QtObject controller

    readonly property bool active: controller.active
    readonly property int kelvin: controller.temperature

    spacing: 12
    width: nt.tooltipWidth

    Column {
        width: parent.width
        spacing: 3

        Text {
            text: !rootNightLightTooltip.controller.available ? "Not answering" : rootNightLightTooltip.active ? rootNightLightTooltip.kelvin + " K" : "Off"
            color: rootNightLightTooltip.active ? rootNightLightTooltip.nt.tint(rootNightLightTooltip.kelvin) : rootNightLightTooltip.nt.tooltipDimColor
            font.pixelSize: rootNightLightTooltip.nt.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            width: parent.width
            text: rootNightLightTooltip.subline()
            textFormat: Text.PlainText
            color: rootNightLightTooltip.nt.tooltipDimColor
            font.pixelSize: rootNightLightTooltip.nt.tooltipBodyPixelSize
            wrapMode: Text.Wrap
        }
    }

    // Warm on the left, neutral on the right, as the screen gets warmer leftwards.
    Item {
        width: parent.width
        height: 44

        Rectangle {
            id: track

            y: 18
            width: parent.width
            height: 6
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: rootNightLightTooltip.nt.warmColor
                }
                GradientStop {
                    position: 1
                    color: rootNightLightTooltip.nt.coolColor
                }
            }
            opacity: rootNightLightTooltip.active ? 0.9 : 0.35
        }

        Repeater {
            model: rootNightLightTooltip.nt.presetOrder

            Item {
                id: preset

                required property string modelData

                readonly property int value: rootNightLightTooltip.nt.presets[modelData]

                x: rootNightLightTooltip.place(value)

                Rectangle {
                    x: -0.5
                    y: track.y - 4
                    width: 1
                    height: track.height + 8
                    color: rootNightLightTooltip.nt.tooltipFaintColor
                }

                Text {
                    x: -width / 2
                    y: track.y + track.height + 7
                    text: preset.modelData
                    color: rootNightLightTooltip.controller.presetName === preset.modelData ? rootNightLightTooltip.nt.tooltipTextColor : rootNightLightTooltip.nt.tooltipFaintColor
                    font.pixelSize: rootNightLightTooltip.nt.tooltipSmallPixelSize
                }
            }
        }

        // Where the screen is now: a dot riding the scale, at neutral when off.
        Rectangle {
            x: rootNightLightTooltip.place(rootNightLightTooltip.active ? rootNightLightTooltip.kelvin : rootNightLightTooltip.nt.neutralKelvin) - width / 2
            y: track.y + track.height / 2 - height / 2
            width: 14
            height: 14
            radius: 7
            color: rootNightLightTooltip.active ? rootNightLightTooltip.nt.tint(rootNightLightTooltip.kelvin) : "transparent"
            border.width: 2
            border.color: rootNightLightTooltip.active ? rootNightLightTooltip.nt.tooltipTextColor : rootNightLightTooltip.nt.tooltipDimColor
        }

        Text {
            text: rootNightLightTooltip.nt.minKelvin + " K"
            color: rootNightLightTooltip.nt.tooltipFaintColor
            font.pixelSize: rootNightLightTooltip.nt.tooltipSmallPixelSize - 1
        }

        Text {
            anchors.right: parent.right
            text: rootNightLightTooltip.nt.neutralKelvin + " K"
            color: rootNightLightTooltip.nt.tooltipFaintColor
            font.pixelSize: rootNightLightTooltip.nt.tooltipSmallPixelSize - 1
        }
    }

    Text {
        text: "Click: on, off, presets  ·  Scroll: " + rootNightLightTooltip.nt.stepKelvin + " K warmer, cooler"
        color: rootNightLightTooltip.nt.tooltipFaintColor
        font.pixelSize: rootNightLightTooltip.nt.tooltipSmallPixelSize
    }

    // 0 at the warmest allowed, the full width at neutral.
    function place(value) {
        const span = nt.neutralKelvin - nt.minKelvin;

        return width * Math.max(0, Math.min(1, (value - nt.minKelvin) / span));
    }

    function subline() {
        if (!controller.available)
            return controller.lastError.length > 0 ? controller.lastError : "hyprsunset does not answer";
        if (!active)
            return "the screen shows its own colours";
        if (controller.presetName)
            return "the " + controller.presetName + " preset";
        return (nt.neutralKelvin - kelvin) + " K warmer than neutral";
    }
}
