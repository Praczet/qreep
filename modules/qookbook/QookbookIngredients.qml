import QtQuick
import "QookbookAmounts.js" as Amounts

// The ingredients, amounts in front, in as many columns as there is room for.
Grid {
    id: rootQookbookIngredients

    required property QtObject st
    required property var recipe
    property real factor: 1
    property int pixelSize: 16
    property int columnWidth: 300

    readonly property var entries: recipe ? recipe.ingredients : []
    readonly property int amountWidth: pixelSize * 4.8

    flow: Grid.TopToBottom
    rows: Math.max(1, Math.ceil(entries.length / Math.max(1, Math.floor((width + columnSpacing) / (columnWidth + columnSpacing)))))
    columnSpacing: 30
    rowSpacing: Math.round(pixelSize * 0.34)

    Repeater {
        model: rootQookbookIngredients.entries

        Row {
            id: line

            required property var modelData
            readonly property string note: Amounts.note(modelData, rootQookbookIngredients.factor)

            spacing: 12

            Text {
                width: rootQookbookIngredients.amountWidth
                horizontalAlignment: Text.AlignRight
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
                textFormat: Text.PlainText
                color: rootQookbookIngredients.st.accentColor
                font.pixelSize: rootQookbookIngredients.pixelSize
                text: Amounts.said(line.modelData, rootQookbookIngredients.factor)
            }
            Text {
                width: rootQookbookIngredients.columnWidth - rootQookbookIngredients.amountWidth - 12
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: Text.StyledText
                color: rootQookbookIngredients.st.textColor
                font.pixelSize: rootQookbookIngredients.pixelSize
                text: Amounts.safe(line.modelData.name) + (line.note ? "  <font color=\"" + rootQookbookIngredients.st.faintColor + "\">" + Amounts.safe(line.note) + "</font>" : "")
            }
        }
    }
}
