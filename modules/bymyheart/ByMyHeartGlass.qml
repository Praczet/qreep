import QtQuick
import QtQuick.Effects

// A pane of glass over the text. The desktop's own blur works behind the whole page and
// cannot soften the words on it, so the pane draws a soft copy of them itself. `behind`
// has to cut the sharp ones out: see `pane` in ByMyHeartBody.
Item {
    id: rootByMyHeartGlass

    required property QtObject st
    required property Item behind
    property real radius: 20

    ShaderEffectSource {
        id: copy

        anchors.fill: parent
        visible: false
        sourceItem: rootByMyHeartGlass.visible ? rootByMyHeartGlass.behind : null
        sourceRect: Qt.rect(rootByMyHeartGlass.x - rootByMyHeartGlass.behind.x, rootByMyHeartGlass.y - rootByMyHeartGlass.behind.y, width, height)
    }

    Rectangle {
        id: shape

        anchors.fill: parent
        radius: rootByMyHeartGlass.radius
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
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
        radius: rootByMyHeartGlass.radius
        border.width: 1
        border.color: rootByMyHeartGlass.st.glassRimColor
        gradient: Gradient {
            GradientStop {
                position: 0
                color: rootByMyHeartGlass.st.glassTopColor
            }

            GradientStop {
                position: 1
                color: rootByMyHeartGlass.st.glassBottomColor
            }
        }
    }
}
