import QtQuick
import "../../components"

// Action chooser: "Open with" for notes, actions for screenshots and files.
// Rows are numbered; the first option is the default.
Item {
    id: rootKipChooser

    required property QtObject kipTheme
    required property string iconFontFamily
    required property string title
    required property var options
    property int selectedIndex: 0
    // Optional image left of the options (screenshots). Empty hides it.
    property string previewSource: ""
    // What the glass lies on and softens; null when the page behind is blurred already.
    property Item behind: null
    // Over pictures, which can be any colour, the glass is smoked so the text stays readable.
    property bool smoked: false
    readonly property bool previewShown: previewSource.length > 0

    signal picked(int index)

    // Options marked "unnumbered" get no number key; the rest count 1, 2, ...
    // in display order, skipping them. Callers map keys with indexForNumber.
    function numberLabel(index) {
        if (options[index] && options[index].unnumbered)
            return "    ";

        let number = 0;
        for (let position = 0; position <= index; position++) {
            if (!options[position].unnumbered)
                number++;
        }
        return number + "  ";
    }

    // Label column fits the longest label in bold, so hints never overlap.
    // FontMetrics.advanceWidth(text) measures without setting a property;
    // writing TextMetrics.text inside this binding was a binding loop.
    readonly property real labelWidth: {
        let widest = 0;

        for (let index = 0; index < options.length; index++)
            widest = Math.max(widest, labelMetrics.advanceWidth(numberLabel(index) + options[index].label));
        return Math.ceil(widest) + 12;
    }

    FontMetrics {
        id: labelMetrics

        font.pixelSize: rootKipChooser.kipTheme.bodyPixelSize
        font.bold: true
    }

    height: chooserColumn.implicitHeight + 20

    QyGlass {
        anchors.fill: parent
        radius: rootKipChooser.kipTheme.chooserRadius
        st: rootKipChooser.kipTheme
        behind: rootKipChooser.behind
        at: behind ? Qt.point(rootKipChooser.x - behind.x, rootKipChooser.y - behind.y) : Qt.point(0, 0)
    }

    Rectangle {
        anchors.fill: parent
        visible: rootKipChooser.smoked
        radius: rootKipChooser.kipTheme.chooserRadius
        color: rootKipChooser.kipTheme.glassSmokeColor
    }

    // It pops up out of the list a little instead of appearing.
    onVisibleChanged: {
        if (visible && !kipTheme.reducedMotion)
            popIn.restart();
    }

    ParallelAnimation {
        id: popIn

        NumberAnimation {
            target: rootKipChooser
            property: "scale"
            from: 0.92
            to: 1
            duration: rootKipChooser.kipTheme.appMoveDuration
            easing.type: Easing.OutBack
            easing.overshoot: 1.6
        }

        NumberAnimation {
            target: rootKipChooser
            property: "opacity"
            from: 0
            to: 1
            duration: rootKipChooser.kipTheme.appFadeDuration
        }
    }

    // The selection plate, gliding like the lists' (the rows sit in a Column, so it
    // cannot be a ListView highlight).
    Rectangle {
        id: glider

        // `count`, not options.length: the rows are made a moment after the options are there.
        readonly property Item row: optionRows.count > 0 ? optionRows.itemAt(Math.min(rootKipChooser.selectedIndex, optionRows.count - 1)) : null
        property bool placed: false

        x: chooserColumn.x
        y: row ? chooserColumn.y + row.y + row.rowY : 0
        width: chooserColumn.width
        height: rootKipChooser.kipTheme.commandRowHeight - 6
        visible: row !== null
        radius: rootKipChooser.kipTheme.rowRadius
        color: rootKipChooser.kipTheme.selectedRowColor
        border.width: 1
        border.color: rootKipChooser.kipTheme.focusBorderColor

        onRowChanged: {
            if (row && !placed)
                Qt.callLater(() => glider.placed = true);
        }

        Behavior on y {
            enabled: glider.placed && !rootKipChooser.kipTheme.reducedMotion

            SpringAnimation {
                spring: rootKipChooser.kipTheme.appGlideSpring
                damping: rootKipChooser.kipTheme.appGlideDamping
                epsilon: 0.3
            }
        }
    }

    Column {
        id: chooserColumn

        anchors {
            left: rootKipChooser.previewShown ? previewFrame.right : parent.left
            right: parent.right
            top: parent.top
            margins: 10
        }
        spacing: 2

        Text {
            width: parent.width
            text: rootKipChooser.title
            color: rootKipChooser.kipTheme.secondaryTextColor
            font.pixelSize: rootKipChooser.kipTheme.metaPixelSize + 1
            elide: Text.ElideMiddle
            bottomPadding: 4
        }

        Repeater {
            id: optionRows

            model: rootKipChooser.options

            // Options may carry a "section"; the first option of each section
            // gets a small header above it. Without sections (KIP), rows are
            // exactly as before.
            Column {
                id: openerItem

                required property var modelData
                required property int index
                readonly property bool newSection: modelData.section !== undefined && (index === 0 || rootKipChooser.options[index - 1].section !== modelData.section)
                // Where the row sits under its section header, for the gliding plate.
                readonly property real rowY: openerRow.y

                width: parent.width

                Text {
                    visible: openerItem.newSection
                    leftPadding: 8
                    topPadding: openerItem.index === 0 ? 0 : 6
                    bottomPadding: 2
                    text: openerItem.modelData.section || ""
                    color: rootKipChooser.kipTheme.tertiaryAccentColor
                    font.pixelSize: rootKipChooser.kipTheme.metaPixelSize
                    font.bold: true
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 1
                }

                Rectangle {
                    id: openerRow

                    readonly property var modelData: openerItem.modelData
                    readonly property int index: openerItem.index

                    readonly property bool selected: index === rootKipChooser.selectedIndex

                    width: openerItem.width
                    height: rootKipChooser.kipTheme.commandRowHeight - 6
                    radius: rootKipChooser.kipTheme.rowRadius
                    // The selected row is drawn by the gliding plate under it.
                    color: !selected && openerMouse.containsMouse ? rootKipChooser.kipTheme.hoveredRowColor : "transparent"

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        // Bold cannot animate; a small step to the right can.
                        x: openerRow.selected ? 8 + rootKipChooser.kipTheme.listSelectedShift : 8
                        spacing: 10

                        Behavior on x {
                            NumberAnimation {
                                duration: rootKipChooser.kipTheme.reducedMotion ? 0 : rootKipChooser.kipTheme.appMoveDuration
                                easing.type: Easing.OutCubic
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            text: openerRow.modelData.icon
                            color: rootKipChooser.kipTheme.accentColor
                            font.family: rootKipChooser.iconFontFamily
                            font.pixelSize: rootKipChooser.kipTheme.iconPixelSize - 2
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: rootKipChooser.labelWidth
                            text: rootKipChooser.numberLabel(openerRow.index) + openerRow.modelData.label
                            color: rootKipChooser.kipTheme.primaryTextColor
                            font.pixelSize: rootKipChooser.kipTheme.bodyPixelSize
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: openerRow.modelData.hint
                            color: rootKipChooser.kipTheme.secondaryTextColor
                            font.pixelSize: rootKipChooser.kipTheme.metaPixelSize + 1
                        }
                    }

                    MouseArea {
                        id: openerMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            rootKipChooser.picked(openerRow.index);
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: previewFrame

        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            margins: 8
        }
        width: rootKipChooser.kipTheme.chooserPreviewWidth
        visible: rootKipChooser.previewShown
        radius: rootKipChooser.kipTheme.rowRadius
        color: rootKipChooser.kipTheme.inputColor
        clip: true

        Image {
            id: previewImage

            anchors.fill: parent
            anchors.margins: 4
            source: rootKipChooser.previewSource
            sourceSize.width: Math.round(width * 1.5)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false
        }

        Text {
            anchors.centerIn: parent
            visible: previewImage.status === Image.Error
            text: "preview failed"
            color: rootKipChooser.kipTheme.secondaryTextColor
            font.pixelSize: rootKipChooser.kipTheme.metaPixelSize
        }
    }
}
