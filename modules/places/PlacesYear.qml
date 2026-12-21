import QtQuick

// A year of commits as one wave, with its months. Point at a week to read it.
Item {
    id: rootPlacesYear

    required property QtObject pt
    required property QtObject numbers
    required property QtObject service
    required property var times

    readonly property var year: numbers.year(times, pt.activityWeeks, new Date())
    readonly property int total: year.total
    readonly property int hovered: mouse.containsMouse ? Math.max(0, Math.min(year.counts.length - 1, Math.round((mouse.mouseX - pt.yearMargin) / (width - 2 * pt.yearMargin) * (year.counts.length - 1)))) : -1
    property real swell: 1

    height: pt.yearHeight + 24

    // The numbers arrive a moment after the page: let the wave rise instead of jump.
    onTotalChanged: rise.restart()

    NumberAnimation {
        id: rise

        target: rootPlacesYear
        property: "swell"
        from: 0
        to: 1
        duration: rootPlacesYear.pt.riseDuration
        easing.type: Easing.OutCubic
    }

    PlacesWave {
        id: wave

        width: parent.width
        height: rootPlacesYear.pt.yearHeight
        numbers: rootPlacesYear.numbers
        counts: rootPlacesYear.year.counts
        peak: rootPlacesYear.year.peak
        margin: rootPlacesYear.pt.yearMargin
        swell: rootPlacesYear.swell
        tone: rootPlacesYear.pt.accentColor
    }

    // The week under the pointer.
    Item {
        readonly property var spot: rootPlacesYear.hovered >= 0 ? wave.point(rootPlacesYear.hovered) : null

        visible: spot !== null
        x: spot?.x ?? 0
        y: spot?.y ?? 0

        Rectangle {
            anchors.centerIn: parent
            width: 22
            height: 22
            radius: 11
            color: Qt.alpha(rootPlacesYear.pt.accentColor, 0.28)
        }

        Rectangle {
            anchors.centerIn: parent
            width: 10
            height: 10
            radius: 5
            color: rootPlacesYear.pt.primaryTextColor
        }
    }

    Repeater {
        model: rootPlacesYear.numbers.months(rootPlacesYear.year.starts)

        Text {
            required property var modelData

            x: wave.point(modelData.week).x - width / 2
            y: rootPlacesYear.pt.yearHeight + 4
            visible: rootPlacesYear.hovered < 0 && x + width < caption.x - 12
            text: Qt.formatDate(modelData.date, "MMM")
            color: rootPlacesYear.pt.secondaryTextColor
            font.pixelSize: rootPlacesYear.pt.quietPixelSize
        }
    }

    Text {
        id: caption

        anchors.right: parent.right
        anchors.rightMargin: rootPlacesYear.pt.yearMargin
        y: rootPlacesYear.pt.yearHeight + 4
        text: rootPlacesYear.hovered < 0 ? rootPlacesYear.commits(rootPlacesYear.total) + " in a year" : "week of " + Qt.formatDate(rootPlacesYear.year.starts[rootPlacesYear.hovered], "d MMM") + "  ·  " + rootPlacesYear.commits(rootPlacesYear.year.counts[rootPlacesYear.hovered])
        color: rootPlacesYear.hovered < 0 ? rootPlacesYear.pt.secondaryTextColor : rootPlacesYear.pt.primaryTextColor
        font.pixelSize: rootPlacesYear.pt.quietPixelSize
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    function commits(count) {
        return count === 0 ? "no commits" : service.formatCount(count) + (count === 1 ? " commit" : " commits");
    }
}
