import QtQuick
import "../../components"
import "QookbookAmounts.js" as Amounts

// One recipe over the whole page: photo, facts and ingredients above, the cooking as a diagram below.
// Stand on a box, and the step stands under it in full. Hand the keys to press().
Item {
    id: rootQookbookSheet

    required property QtObject st
    required property var recipe
    property real factor: 1
    property real presence: 1
    property bool covered: false

    readonly property var diagram: recipe.diagram && recipe.diagram.nodes.length > 0 ? recipe.diagram : null
    readonly property int current: stage.item ? stage.item.current : -1
    readonly property int stepAt: diagram && current >= 0 ? diagram.steps[current] : -1
    readonly property var step: stepAt >= 0 ? recipe.steps[stepAt] : null
    readonly property int margin: 64
    readonly property int headHeight: Math.max(photo.height, words.height)

    Column {
        id: words

        x: rootQookbookSheet.margin + photo.width + 56
        y: 56
        width: parent.width - x - rootQookbookSheet.margin
        spacing: 6

        Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: rootQookbookSheet.st.textColor
            font.pixelSize: 46
            font.weight: Font.Light
            text: rootQookbookSheet.recipe.title
        }
        Repeater {
            model: rootQookbookSheet.recipe.lines

            Text {
                required property string modelData

                width: words.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                color: rootQookbookSheet.st.dimColor
                font.pixelSize: 17
                text: modelData
            }
        }
        Text {
            width: parent.width
            visible: text.length > 0
            topPadding: 4
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: rootQookbookSheet.st.textColor
            font.family: rootQookbookSheet.st.machineFamily
            font.pixelSize: 17
            text: rootQookbookSheet.recipe.mine.join("  ")
        }
        Text {
            topPadding: 12
            bottomPadding: 6
            color: rootQookbookSheet.st.accentColor
            font.pixelSize: 15
            textFormat: Text.PlainText
            text: "−  " + Amounts.label(rootQookbookSheet.recipe, rootQookbookSheet.factor) + "  +" + (rootQookbookSheet.factor === 1 ? "" : "     the steps still say the amounts of the page")
        }
        QookbookIngredients {
            width: parent.width
            st: rootQookbookSheet.st
            recipe: rootQookbookSheet.recipe
            factor: rootQookbookSheet.factor
            pixelSize: 19
            columnWidth: 360
        }
    }

    QookbookPhoto {
        id: photo

        x: rootQookbookSheet.margin
        y: 60
        width: Math.min(480, rootQookbookSheet.width * 0.26)
        height: width * 0.78
        st: rootQookbookSheet.st
        recipe: rootQookbookSheet.recipe
        capsPixelSize: 46
        radius: 28
    }

    Loader {
        id: stage

        y: 60 + rootQookbookSheet.headHeight + 24
        width: parent.width
        height: Math.max(0, foot.y - y - 12)
        active: rootQookbookSheet.diagram !== null
        sourceComponent: QyDiagramStage {
            st: rootQookbookSheet.st
            diagram: rootQookbookSheet.diagram
            covered: rootQookbookSheet.covered
            presence: rootQookbookSheet.presence
            headRoom: 10
            margin: 30
            // It stands still while all of it can be read.
            reading: 0.75
            // The eye moves, and the curves of a Shape ignore `clip`.
            layer.enabled: current >= 0
        }
    }

    // A page without a diagram has its steps to read.
    Flickable {
        x: rootQookbookSheet.margin
        y: stage.y
        width: parent.width - x * 2
        height: stage.height + foot.height
        visible: rootQookbookSheet.diagram === null
        clip: true
        contentHeight: steps.height
        boundsBehavior: Flickable.StopAtBounds

        QookbookSteps {
            id: steps

            width: Math.min(parent.width, 1100)
            st: rootQookbookSheet.st
            recipe: rootQookbookSheet.recipe
            pixelSize: 19
            tipsToo: true
        }
    }

    // The step in full, and before you walk what is good to know. Its place is always there, so the
    // diagram stands still.
    Item {
        id: foot

        y: parent.height - 58 - height
        width: parent.width
        height: 92

        Text {
            anchors.centerIn: parent
            width: Math.min(parent.width - rootQookbookSheet.margin * 2, 1240)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            height: parent.height
            wrapMode: Text.Wrap
            fontSizeMode: Text.Fit
            minimumPixelSize: 14
            textFormat: Text.StyledText
            color: rootQookbookSheet.st.textColor
            font.pixelSize: 23
            font.weight: Font.Light
            visible: rootQookbookSheet.step !== null
            text: rootQookbookSheet.step ? "<font color=\"" + rootQookbookSheet.st.accentColor + "\">" + (rootQookbookSheet.stepAt + 1) + "</font>&nbsp;&nbsp;<b>" + Amounts.safe(rootQookbookSheet.step.title) + "</b> " + Amounts.safe(rootQookbookSheet.step.text) : ""
        }
        Text {
            anchors.centerIn: parent
            width: Math.min(parent.width - rootQookbookSheet.margin * 2, 1240)
            horizontalAlignment: Text.AlignHCenter
            visible: rootQookbookSheet.diagram !== null && rootQookbookSheet.current < 0
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: rootQookbookSheet.st.dimColor
            font.pixelSize: 16
            lineHeight: 1.2
            text: rootQookbookSheet.recipe.tips.join("\n")
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        textFormat: Text.PlainText
        color: rootQookbookSheet.st.faintColor
        font.pixelSize: rootQookbookSheet.st.hintPixelSize
        text: (rootQookbookSheet.diagram ? (rootQookbookSheet.current < 0 ? "arrows walk" : "f  the whole") + "  ·  " : "") + "+ −  for more or fewer  ·  ctrl+o  open the page with…  ·  esc  back"
    }

    function press(event): bool {
        return stage.item ? stage.item.press(event) : false;
    }
}
