import QtQuick

// The selection plate of KIP's lists, the same one the launcher has: it glides from
// row to row on a spring instead of jumping. Give it to a ListView as `highlight`
// with highlightFollowsCurrentItem: false, and the row it should sit on as target.
// A row can say where on it the plate goes (plateY, plateHeight) when part of it is
// something else, such as a group header above the row.
Rectangle {
    id: rootKipGlider

    required property QtObject kipTheme
    property Item target: null
    // False until it has sat on a row once, so it does not fly in from the corner.
    property bool placed: false

    readonly property bool moves: placed && !kipTheme.reducedMotion

    x: target ? target.x : 0
    y: target ? target.y + (target.plateY ?? 0) : 0
    width: target ? target.width : 0
    height: target ? (target.plateHeight ?? target.height) : 0
    visible: target !== null
    radius: kipTheme.rowRadius
    color: kipTheme.selectedRowColor
    border.width: 1
    border.color: kipTheme.focusBorderColor

    onTargetChanged: {
        if (target && !placed)
            Qt.callLater(() => rootKipGlider.placed = true);
    }

    Behavior on y {
        enabled: rootKipGlider.moves

        SpringAnimation {
            spring: rootKipGlider.kipTheme.appGlideSpring
            damping: rootKipGlider.kipTheme.appGlideDamping
            epsilon: 0.3
        }
    }

    Behavior on x {
        enabled: rootKipGlider.moves

        SpringAnimation {
            spring: rootKipGlider.kipTheme.appGlideSpring
            damping: rootKipGlider.kipTheme.appGlideDamping
            epsilon: 0.3
        }
    }

    Behavior on height {
        enabled: rootKipGlider.moves

        NumberAnimation {
            duration: rootKipGlider.kipTheme.appMoveDuration
            easing.type: Easing.OutCubic
        }
    }
}
