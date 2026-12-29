import QtQuick
import QtQuick.Effects

// A pane of glass over something on the same page. The desktop's own blur works behind the
// whole page and cannot soften what is on it, so the pane draws a soft copy of `behind`
// itself. `behind` has to cut the sharp part out: see `pane` in ByMyHeartBody. Without
// `behind` it is only the glass, for a page that is already blurred.
// `st` needs glassTopColor, glassBottomColor and glassRimColor.
Item {
    id: rootQyGlass

    required property QtObject st
    property Item behind: null
    // Where the pane lies on `behind`. The default is for two siblings.
    property point at: behind ? Qt.point(x - behind.x, y - behind.y) : Qt.point(0, 0)
    property real radius: 20

    ShaderEffectSource {
        id: copy

        anchors.fill: parent
        visible: false
        sourceItem: rootQyGlass.visible ? rootQyGlass.behind : null
        sourceRect: Qt.rect(rootQyGlass.at.x, rootQyGlass.at.y, width, height)
    }

    Rectangle {
        id: shape

        anchors.fill: parent
        radius: rootQyGlass.radius
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: rootQyGlass.behind !== null
        source: copy
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 48
        maskEnabled: true
        maskSource: shape
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    // The glass itself: a breath of light from above, and a thin rim.
    Rectangle {
        anchors.fill: parent
        radius: rootQyGlass.radius
        border.width: 1
        border.color: rootQyGlass.st.glassRimColor
        gradient: Gradient {
            GradientStop {
                position: 0
                color: rootQyGlass.st.glassTopColor
            }

            GradientStop {
                position: 1
                color: rootQyGlass.st.glassBottomColor
            }
        }
    }
}
