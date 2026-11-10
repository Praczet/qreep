import QtQuick

// The end of a definition set, on top of the game: how it went, then every word
// you missed with what it means. Enter (handled by the panel) starts a new set.
Item {
    id: rootHabloSetSummary

    required property QtObject st
    required property QtObject service
    required property string interfaceLanguage
    required property QtObject game
    property bool peeking: false

    readonly property var results: game.results
    readonly property var missed: results.filter(result => !result.correct)
    readonly property int firstTry: results.filter(result => result.correct).length
    readonly property color verdictColor: game.verdict === "lost" ? st.wrongColor : game.verdict === "exact" ? st.correctColor : st.nearColor

    visible: game.verdict !== ""

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    // Dims the finished set so the summary is the only thing to read.
    Rectangle {
        anchors.fill: parent
        color: rootHabloSetSummary.st.summaryBackdropColor
    }

    // Swallow clicks so the answers underneath cannot be pressed through it.
    MouseArea {
        anchors.fill: parent
    }

    HabloCard {
        anchors.centerIn: parent
        width: Math.min(parent.width - rootHabloSetSummary.st.panelPadding * 2, rootHabloSetSummary.st.setSummaryWidth)
        st: rootHabloSetSummary.st
        color: rootHabloSetSummary.st.summaryCardColor
        border.color: rootHabloSetSummary.st.accentColor

        Text {
            width: parent.width
            text: rootHabloSetSummary.t({ exact: "setExact", won: "setWon", lost: "setLost" }[rootHabloSetSummary.game.verdict] || "setWon")
            color: rootHabloSetSummary.verdictColor
            font.pixelSize: rootHabloSetSummary.st.bodyPixelSize
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootHabloSetSummary.st.sectionSpacing * 2

            Repeater {
                model: [
                    { value: rootHabloSetSummary.firstTry + " / " + rootHabloSetSummary.results.length, label: rootHabloSetSummary.t("setFirstTry") },
                    { value: String(rootHabloSetSummary.game.wrongPicks), label: rootHabloSetSummary.t("setMistakes") },
                    { value: rootHabloSetSummary.game.lives + " / " + rootHabloSetSummary.game.maxLives, label: rootHabloSetSummary.t("lives") }
                ]

                Column {
                    required property var modelData

                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.value
                        color: rootHabloSetSummary.st.primaryTextColor
                        font.pixelSize: rootHabloSetSummary.st.activityStatPixelSize
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.label
                        color: rootHabloSetSummary.st.secondaryTextColor
                        font.pixelSize: rootHabloSetSummary.st.headerPixelSize
                    }
                }
            }
        }

        Text {
            width: parent.width
            text: rootHabloSetSummary.missed.length > 0 ? rootHabloSetSummary.t("setMissed") : rootHabloSetSummary.t("setNoneMissed")
            color: rootHabloSetSummary.st.secondaryTextColor
            font.pixelSize: rootHabloSetSummary.st.headerPixelSize
            font.bold: rootHabloSetSummary.missed.length > 0
            horizontalAlignment: rootHabloSetSummary.missed.length > 0 ? Text.AlignLeft : Text.AlignHCenter
        }

        Repeater {
            model: rootHabloSetSummary.missed

            Item {
                id: missedRow

                required property var modelData

                width: parent.width
                height: Math.max(missedWord.implicitHeight, missedDefinition.implicitHeight)

                Text {
                    id: missedWord

                    width: rootHabloSetSummary.st.setSummaryWordWidth
                    text: missedRow.modelData.word
                    color: rootHabloSetSummary.st.wrongColor
                    font.pixelSize: rootHabloSetSummary.st.carnetBodyPixelSize
                    font.bold: true
                    elide: Text.ElideRight
                }

                Text {
                    id: missedDefinition

                    anchors.left: missedWord.right
                    anchors.right: parent.right
                    text: rootHabloSetSummary.peeking ? missedRow.modelData.en : missedRow.modelData.definition
                    color: rootHabloSetSummary.st.primaryTextColor
                    font.pixelSize: rootHabloSetSummary.st.carnetBodyPixelSize
                    wrapMode: Text.WordWrap
                }
            }
        }

        Text {
            width: parent.width
            text: rootHabloSetSummary.t("hintDefinitionDone")
            color: rootHabloSetSummary.st.secondaryTextColor
            font.pixelSize: rootHabloSetSummary.st.hintPixelSize
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
