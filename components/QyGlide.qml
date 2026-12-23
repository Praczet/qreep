import QtQuick

// The one highlight of a list. It glides to the chosen row like a drop: the front
// edge leaves first, the back edge follows, so a long way stretches it.
Rectangle {
    id: rootQyGlide

    required property QtObject tokens
    property real targetX: 0
    property real targetY: 0
    property real rowHeight: tokens.cardHeight

    property real front: targetY
    property real back: targetY
    // The first place is not a journey.
    property bool settled: false

    x: targetX
    y: Math.min(front, back)
    height: rowHeight + Math.abs(front - back)
    radius: tokens.cardRadius
    color: tokens.selectedColor

    Timer {
        interval: 80
        running: true
        onTriggered: rootQyGlide.settled = true
    }

    Behavior on x {
        enabled: rootQyGlide.settled

        SpringAnimation {
            spring: rootQyGlide.tokens.glideSpring
            damping: rootQyGlide.tokens.glideDamping
            epsilon: 0.25
        }
    }

    Behavior on front {
        enabled: rootQyGlide.settled

        SpringAnimation {
            spring: rootQyGlide.tokens.glideSpring
            damping: rootQyGlide.tokens.glideDamping
            epsilon: 0.25
        }
    }

    Behavior on back {
        enabled: rootQyGlide.settled

        SpringAnimation {
            spring: rootQyGlide.tokens.glideTailSpring
            damping: rootQyGlide.tokens.glideDamping
            epsilon: 0.25
        }
    }
}
