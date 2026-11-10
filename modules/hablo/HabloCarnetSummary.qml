import QtQuick

// The Carnet's Bilan: how each game goes, which words keep losing, and what kind
// of mistakes you make. All from the attempts log; the bars only compare, they do
// not grade.
Item {
    id: rootHabloCarnetSummary

    required property QtObject st
    required property QtObject service
    required property string interfaceLanguage

    readonly property var games: ["hangman", "puzzle", "cover", "definition", "cards", "understand"]
    readonly property var tasks: service.totals.tasks
    readonly property var kinds: service.totals.kinds
    // Grouped by where the mistake can happen.
    readonly property var kindGroups: [
        { title: "cover", kinds: ["accent", "wrong", "missing", "extra"] },
        { title: "puzzle", kinds: ["misplaced", "fake"] },
        { title: "definition", kinds: ["close", "unrelated"] }
    ]
    readonly property var worstWords: {
        const stats = service.wordStats;

        // Stories are logged under their id; only real words belong in this list.
        const words = service.cards.map(item => service.clean(item.word));

        return Object.keys(stats).filter(word => words.indexOf(word) >= 0 && stats[word].attempts >= st.summaryMinAttempts).map(word => ({
                    word: word,
                    attempts: stats[word].attempts,
                    exact: stats[word].exact,
                    rate: stats[word].exact / stats[word].attempts
                })).sort((left, right) => left.rate - right.rate || right.attempts - left.attempts).slice(0, st.summaryWorstCount);
    }
    readonly property var pieces: service.wordStats ? service.troubleEverywhere(st.summaryPieceCount) : []

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    function percent(part, whole) {
        return whole > 0 ? Math.round(part / whole * 100) + " %" : "—";
    }

    // Label, a bar filled by share, and a value on the right.
    component BarRow: Item {
        id: barRow

        required property string label
        required property real share
        required property string value
        property color fill: rootHabloCarnetSummary.st.accentColor

        width: parent.width
        height: rootHabloCarnetSummary.st.summaryRowHeight

        Text {
            id: barLabel

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: rootHabloCarnetSummary.st.summaryLabelWidth
            text: barRow.label
            color: rootHabloCarnetSummary.st.primaryTextColor
            font.pixelSize: rootHabloCarnetSummary.st.headerPixelSize
            elide: Text.ElideRight
        }

        Rectangle {
            id: track

            anchors.left: barLabel.right
            anchors.right: barValue.left
            anchors.rightMargin: rootHabloCarnetSummary.st.accentKeySpacing * 2
            anchors.verticalCenter: parent.verticalCenter
            height: rootHabloCarnetSummary.st.summaryBarHeight
            radius: height / 2
            color: rootHabloCarnetSummary.st.activityEmptyColor

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, barRow.share))
                height: parent.height
                radius: parent.radius
                color: barRow.fill
            }
        }

        Text {
            id: barValue

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: rootHabloCarnetSummary.st.summaryValueWidth
            text: barRow.value
            color: rootHabloCarnetSummary.st.secondaryTextColor
            font.pixelSize: rootHabloCarnetSummary.st.headerPixelSize
            horizontalAlignment: Text.AlignRight
        }
    }

    component CardTitle: Text {
        width: parent.width
        color: rootHabloCarnetSummary.st.secondaryTextColor
        font.pixelSize: rootHabloCarnetSummary.st.headerPixelSize
        font.bold: true
    }

    component Quiet: Text {
        width: parent.width
        color: rootHabloCarnetSummary.st.secondaryTextColor
        font.pixelSize: rootHabloCarnetSummary.st.headerPixelSize
        wrapMode: Text.WordWrap
    }

    Row {
        anchors.fill: parent
        spacing: rootHabloCarnetSummary.st.sectionSpacing

        Column {
            width: (parent.width - parent.spacing) / 2
            spacing: rootHabloCarnetSummary.st.sectionSpacing

            HabloCard {
                width: parent.width
                st: rootHabloCarnetSummary.st

                CardTitle {
                    text: rootHabloCarnetSummary.t("summaryGames")
                }

                Column {
                    width: parent.width

                    Repeater {
                        model: rootHabloCarnetSummary.games

                        BarRow {
                            required property string modelData
                            readonly property var record: rootHabloCarnetSummary.tasks[modelData] || { attempts: 0, exact: 0 }

                            label: rootHabloCarnetSummary.t(modelData)
                            share: record.attempts > 0 ? record.exact / record.attempts : 0
                            value: rootHabloCarnetSummary.percent(record.exact, record.attempts) + "  ·  " + record.attempts
                        }
                    }
                }

                Quiet {
                    text: rootHabloCarnetSummary.t("summaryGamesNote")
                    font.pixelSize: rootHabloCarnetSummary.st.hintPixelSize
                }
            }

            HabloCard {
                width: parent.width
                st: rootHabloCarnetSummary.st

                CardTitle {
                    text: rootHabloCarnetSummary.t("summaryWorst")
                }

                Quiet {
                    visible: rootHabloCarnetSummary.worstWords.length === 0
                    text: rootHabloCarnetSummary.t("summaryWorstNone")
                }

                Column {
                    width: parent.width

                    Repeater {
                        model: rootHabloCarnetSummary.worstWords

                        BarRow {
                            required property var modelData

                            label: modelData.word
                            // Red grows with the misses.
                            share: 1 - modelData.rate
                            value: modelData.exact + " / " + modelData.attempts
                            fill: rootHabloCarnetSummary.st.wrongColor
                        }
                    }
                }
            }
        }

        Column {
            width: (parent.width - parent.spacing) / 2
            spacing: rootHabloCarnetSummary.st.sectionSpacing

            HabloCard {
                width: parent.width
                st: rootHabloCarnetSummary.st

                CardTitle {
                    text: rootHabloCarnetSummary.t("summaryKinds")
                }

                Repeater {
                    model: rootHabloCarnetSummary.kindGroups

                    Column {
                        id: kindGroup

                        required property var modelData
                        readonly property int most: Math.max(1, ...modelData.kinds.map(kind => rootHabloCarnetSummary.kinds[kind] || 0))

                        width: parent.width

                        Text {
                            text: rootHabloCarnetSummary.t(kindGroup.modelData.title)
                            color: rootHabloCarnetSummary.st.accentColor
                            font.pixelSize: rootHabloCarnetSummary.st.hintPixelSize
                        }

                        Repeater {
                            model: kindGroup.modelData.kinds

                            BarRow {
                                required property string modelData
                                readonly property int count: rootHabloCarnetSummary.kinds[modelData] || 0

                                label: rootHabloCarnetSummary.t("kind_" + modelData)
                                share: count / kindGroup.most
                                value: String(count)
                                fill: rootHabloCarnetSummary.st.nearColor
                            }
                        }
                    }
                }
            }

            HabloCard {
                width: parent.width
                st: rootHabloCarnetSummary.st

                CardTitle {
                    text: rootHabloCarnetSummary.t("summaryPieces")
                }

                Quiet {
                    visible: rootHabloCarnetSummary.pieces.length === 0
                    text: rootHabloCarnetSummary.t("summaryPiecesNone")
                }

                Flow {
                    width: parent.width
                    spacing: rootHabloCarnetSummary.st.accentKeySpacing

                    Repeater {
                        model: rootHabloCarnetSummary.pieces

                        Rectangle {
                            required property var modelData

                            width: pieceText.implicitWidth + rootHabloCarnetSummary.st.sectionSpacing
                            height: pieceText.implicitHeight + rootHabloCarnetSummary.st.accentKeySpacing * 2
                            radius: rootHabloCarnetSummary.st.controlRadius
                            color: "transparent"
                            border.width: 1
                            border.color: rootHabloCarnetSummary.st.borderColor

                            Text {
                                id: pieceText

                                anchors.centerIn: parent
                                text: parent.modelData.piece + "  " + parent.modelData.count
                                color: rootHabloCarnetSummary.st.wrongColor
                                font.pixelSize: rootHabloCarnetSummary.st.headerPixelSize
                            }
                        }
                    }
                }
            }
        }
    }
}
