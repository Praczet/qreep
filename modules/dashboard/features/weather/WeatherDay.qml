import QtQuick

// One day of the week on the weather card: its name, an icon, the rain chance when it
// matters, and the day's low to high as a bar on the week's shared scale. Today also
// carries a dot for the temperature now.
Item {
    id: rootWeatherDay

    required property QtObject wt
    property string name
    property url icon
    property int rain: 0
    property real low: 0
    property real high: 0
    property real weekLow: 0
    property real weekHigh: 1
    property bool selected: false
    // NaN when not today.
    property real current: NaN

    height: wt.rowHeight

    function place(temp, width) {
        return width * (temp - weekLow) / Math.max(1, weekHigh - weekLow);
    }

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -8
        anchors.rightMargin: -8
        radius: 8
        color: rootWeatherDay.wt.highlightColor
        visible: rootWeatherDay.selected
    }

    Text {
        id: nameText

        anchors.verticalCenter: parent.verticalCenter
        width: 52
        text: rootWeatherDay.name
        color: rootWeatherDay.selected ? rootWeatherDay.wt.textColor : rootWeatherDay.wt.dimColor
        font.pixelSize: rootWeatherDay.wt.bodyPixelSize
        font.weight: rootWeatherDay.selected ? Font.DemiBold : Font.Normal
    }

    Image {
        id: iconImage

        anchors.left: nameText.right
        anchors.verticalCenter: parent.verticalCenter
        width: rootWeatherDay.wt.rowIconSize
        height: width
        source: rootWeatherDay.icon
        sourceSize.width: width
        sourceSize.height: height
    }

    Text {
        id: rainText

        anchors.left: iconImage.right
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        text: rootWeatherDay.rain >= 30 ? rootWeatherDay.rain + "%" : ""
        color: rootWeatherDay.wt.rainColor
        font.pixelSize: rootWeatherDay.wt.smallPixelSize
        font.features: { "tnum": 1 }
    }

    Text {
        id: lowText

        anchors.left: rainText.right
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        horizontalAlignment: Text.AlignRight
        text: Math.round(rootWeatherDay.low) + "°"
        color: rootWeatherDay.wt.dimColor
        font.pixelSize: rootWeatherDay.wt.bodyPixelSize
        font.features: { "tnum": 1 }
    }

    Item {
        id: bar

        anchors.left: lowText.right
        anchors.leftMargin: 10
        anchors.right: highText.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 6

        Rectangle {
            anchors.fill: parent
            radius: 3
            color: rootWeatherDay.wt.trackColor
        }

        Rectangle {
            x: rootWeatherDay.place(rootWeatherDay.low, bar.width)
            width: Math.max(6, rootWeatherDay.place(rootWeatherDay.high, bar.width) - x)
            height: parent.height
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: rootWeatherDay.wt.coolColor
                }

                GradientStop {
                    position: 1
                    color: rootWeatherDay.wt.warmColor
                }
            }
        }

        Rectangle {
            visible: !isNaN(rootWeatherDay.current)
            x: rootWeatherDay.place(rootWeatherDay.current, bar.width) - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 10
            radius: 5
            color: rootWeatherDay.wt.textColor
            border.width: 2
            border.color: rootWeatherDay.wt.trackColor
        }
    }

    Text {
        id: highText

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        horizontalAlignment: Text.AlignRight
        text: Math.round(rootWeatherDay.high) + "°"
        color: rootWeatherDay.wt.textColor
        font.pixelSize: rootWeatherDay.wt.bodyPixelSize
        font.features: { "tnum": 1 }
    }
}
