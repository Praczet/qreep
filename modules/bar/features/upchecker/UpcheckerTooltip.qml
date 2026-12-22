import QtQuick

// The pill's tooltip: how many updates wait, the biggest changes first with the part
// of the version that moved lit up, and what the update will ask of you afterwards.
Column {
    id: rootUpcheckerTooltip

    required property QtObject ut
    required property QtObject service

    readonly property var sorted: service.updates.map(update => Object.assign({ size: changeSize(update.oldVer, update.newVer) }, update)).sort((left, right) => rank(right.size) - rank(left.size) || left.name.localeCompare(right.name))
    readonly property var shown: sorted.slice(0, ut.tooltipMaxRows)
    readonly property string afterwards: afterText()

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

                readonly property int same: rootUpcheckerTooltip.commonPrefix(modelData.oldVer, modelData.newVer)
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
        color: rootUpcheckerTooltip.ut.dimColor
        font.pixelSize: rootUpcheckerTooltip.ut.tooltipSmallPixelSize
    }

    // "big": the first number moved (2.x -> 3.x). "new": a new release.
    // "rebuild": only the package release after the dash changed; same program.
    function changeSize(oldVer, newVer) {
        const strip = version => String(version || "").replace(/^\d+:/, "");
        const [oldUp] = strip(oldVer).split("-");
        const [newUp] = strip(newVer).split("-");

        if (oldUp === newUp)
            return "rebuild";
        const oldMajor = oldUp.split(/[.+_]/)[0];
        const newMajor = newUp.split(/[.+_]/)[0];

        return oldMajor !== newMajor ? "big" : "new";
    }

    function rank(size) {
        return size === "big" ? 2 : size === "new" ? 1 : 0;
    }

    // Where the versions part, backed up to the start of that number.
    function commonPrefix(oldVer, newVer) {
        const a = String(oldVer || "");
        const b = String(newVer || "");
        let index = 0;

        while (index < a.length && index < b.length && a[index] === b[index])
            index++;
        while (index > 0 && /[0-9a-z]/i.test(b[index - 1]))
            index--;
        return index;
    }

    // What the update will want afterwards, from the same package lists restart-check uses.
    function afterText() {
        const names = service.updates.map(update => update.name);
        const reboot = String(service.restartRebootPackages).split(",");
        const session = String(service.restartSessionPackages).split(",");

        if (names.some(name => /^linux(-lts|-zen|-hardened)?$/.test(name) || reboot.includes(name)))
            return "Afterwards: a reboot (" + names.filter(name => /^linux/.test(name) || reboot.includes(name)).join(", ") + ").";
        if (names.some(name => session.includes(name)))
            return "Afterwards: log out and back in (" + names.filter(name => session.includes(name)).join(", ") + ").";
        return names.length > 0 ? "Nothing to restart afterwards." : "";
    }
}
