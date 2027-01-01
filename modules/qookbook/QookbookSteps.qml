import QtQuick
import "QookbookAmounts.js" as Amounts

// The steps in full, with their numbers, and what is good to know under them when there is room.
Column {
    id: rootQookbookSteps

    required property QtObject st
    required property var recipe
    property int pixelSize: 16
    property bool tipsToo: false

    spacing: Math.round(pixelSize * 0.55)

    Repeater {
        model: rootQookbookSteps.recipe ? rootQookbookSteps.recipe.steps : []

        Row {
            id: line

            required property var modelData
            required property int index

            spacing: 12

            Text {
                width: rootQookbookSteps.pixelSize * 1.2
                horizontalAlignment: Text.AlignRight
                color: rootQookbookSteps.st.accentColor
                font.pixelSize: rootQookbookSteps.pixelSize
                text: line.index + 1
            }
            Text {
                width: rootQookbookSteps.width - x
                wrapMode: Text.Wrap
                textFormat: Text.StyledText
                color: rootQookbookSteps.st.textColor
                font.pixelSize: rootQookbookSteps.pixelSize
                text: (line.modelData.title ? "<b>" + Amounts.safe(line.modelData.title) + "</b> " : "") + Amounts.safe(line.modelData.text)
            }
        }
    }

    Repeater {
        model: rootQookbookSteps.recipe && rootQookbookSteps.tipsToo ? rootQookbookSteps.recipe.tips : []

        Text {
            required property string modelData

            x: rootQookbookSteps.pixelSize * 1.2 + 12
            width: rootQookbookSteps.width - x
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            color: rootQookbookSteps.st.dimColor
            font.pixelSize: rootQookbookSteps.pixelSize - 1
            text: modelData
        }
    }
}
