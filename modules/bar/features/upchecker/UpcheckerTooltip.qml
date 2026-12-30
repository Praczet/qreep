import QtQuick

// The pill's tooltip: how many updates wait, the biggest changes first with the part
// of the version that moved lit up, and what the update will ask of you afterwards.
Column {
    id: rootUpcheckerTooltip

    required property QtObject ut
    required property QtObject service

    readonly property var sorted: versions.sorted(service.updates, service.restartRebootPackages, service.restartSessionPackages)
    readonly property var shown: sorted.slice(0, ut.tooltipMaxRows)
    readonly property string afterwards: versions.afterwards(service.updates, service.restartRebootPackages, service.restartSessionPackages)

    readonly property UpcheckerVersions versions: UpcheckerVersions {}

    spacing: 10
    topPadding: 2
    bottomPadding: 2

    Row {
        spacing: 12

        Text {
            id: count

            text: rootUpcheckerTooltip.service.loadingUpdates && rootUpcheckerTooltip.service.updates.length === 0 ? "…" : String(rootUpcheckerTooltip.service.updates.length)
            color: rootUpcheckerTooltip.service.updates.length > 0 ? rootUpcheckerTooltip.ut.accentColor : rootUpcheckerTooltip.ut.goodColor
            font.pixelSize: rootUpcheckerTooltip.ut.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            anchors.baseline: count.baseline
            text: rootUpcheckerTooltip.service.loadingUpdates ? "checking…" : rootUpcheckerTooltip.service.error.length > 0 ? "could not check" : rootUpcheckerTooltip.service.updates.length === 1 ? "update waiting" : rootUpcheckerTooltip.service.updates.length > 0 ? "updates waiting" : "all up to date"
            color: rootUpcheckerTooltip.ut.dimColor
            font.pixelSize: rootUpcheckerTooltip.ut.tooltipBodyPixelSize
        }
    }

    // A restart owed by updates already installed.
    Text {
        visible: rootUpcheckerTooltip.service.restartNeeded
        text: rootUpcheckerTooltip.service.restartSummary + (rootUpcheckerTooltip.service.restartDetails ? "  ·  " + rootUpcheckerTooltip.service.restartDetails : "")
        color: rootUpcheckerTooltip.ut.warningColor
        font.pixelSize: rootUpcheckerTooltip.ut.tooltipBodyPixelSize
        width: Math.min(implicitWidth, rootUpcheckerTooltip.ut.tooltipWidth)
        elide: Text.ElideRight
    }

    Column {
        visible: rootUpcheckerTooltip.shown.length > 0
        spacing: 5

        Repeater {
            model: rootUpcheckerTooltip.shown

            Row {
                id: line

                required property var modelData

                readonly property int same: rootUpcheckerTooltip.versions.commonPrefix(modelData.oldVer, modelData.newVer)
                readonly property color tone: modelData.size === "big" ? rootUpcheckerTooltip.ut.warningColor : modelData.size === "new" ? rootUpcheckerTooltip.ut.accentColor : rootUpcheckerTooltip.ut.dimColor

                spacing: 10

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7
                    height: 7
                    radius: 3.5
                    color: line.modelData.size === "rebuild" ? "transparent" : line.tone
                    border.width: 1.5
                    border.color: line.tone
                }

                Text {
                    width: rootUpcheckerTooltip.ut.tooltipNameWidth
                    text: line.modelData.name
                    textFormat: Text.PlainText
                    color: rootUpcheckerTooltip.ut.textColor
                    font.pixelSize: rootUpcheckerTooltip.ut.tooltipBodyPixelSize
                    elide: Text.ElideRight
                }

                // The new version, with the part that moved in the change's colour.
                Row {
                    Text {
                        text: line.modelData.newVer.slice(0, line.same)
                        textFormat: Text.PlainText
                        color: rootUpcheckerTooltip.ut.dimColor
                        font.pixelSize: rootUpcheckerTooltip.ut.tooltipSmallPixelSize
                        font.family: "monospace"
                    }

                    Text {
                        text: line.modelData.newVer.slice(line.same)
                        textFormat: Text.PlainText
                        color: line.tone
                        font.pixelSize: rootUpcheckerTooltip.ut.tooltipSmallPixelSize
                        font.family: "monospace"
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    Text {
        visible: rootUpcheckerTooltip.sorted.length > rootUpcheckerTooltip.shown.length
        text: "and " + (rootUpcheckerTooltip.sorted.length - rootUpcheckerTooltip.shown.length) + " more"
        color: rootUpcheckerTooltip.ut.dimColor
        font.pixelSize: rootUpcheckerTooltip.ut.tooltipSmallPixelSize
        leftPadding: 17
    }

    Text {
        visible: text.length > 0
        text: rootUpcheckerTooltip.afterwards
        width: Math.min(implicitWidth, rootUpcheckerTooltip.ut.tooltipWidth)
        elide: Text.ElideRight
        color: rootUpcheckerTooltip.ut.dimColor
        font.pixelSize: rootUpcheckerTooltip.ut.tooltipSmallPixelSize
    }

    Text {
        text: "Click: the full list"
        color: rootUpcheckerTooltip.ut.faintColor
        font.pixelSize: rootUpcheckerTooltip.ut.tooltipSmallPixelSize
    }
}
