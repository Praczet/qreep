import QtQuick

// How big an update is, read from its two versions. Used by the tooltip and the panel.
// No Quickshell in here, so qmltestrunner can load it: tests/tst_upchecker_versions.qml.
QtObject {
    id: rootUpcheckerVersions

    // "big": the first number moved (2.x -> 3.x). "new": a new release.
    // "rebuild": only the package release after the dash changed; same program.
    function changeSize(oldVer, newVer) {
        const strip = version => String(version || "").replace(/^\d+:/, "");
        const oldUp = strip(oldVer).split("-")[0];
        const newUp = strip(newVer).split("-")[0];

        if (oldUp === newUp)
            return "rebuild";
        return oldUp.split(/[.+_]/)[0] !== newUp.split(/[.+_]/)[0] ? "big" : "new";
    }

    function rank(size) {
        return size === "big" ? 2 : size === "new" ? 1 : 0;
    }

    // What installing this package will ask of you: "reboot", "session" or "".
    // The kernels, plus the same package lists restart-check uses.
    function restartKind(name, rebootPackages, sessionPackages) {
        if (/^linux(-lts|-zen|-hardened)?$/.test(name) || String(rebootPackages || "").split(",").includes(name))
            return "reboot";
        return String(sessionPackages || "").split(",").includes(name) ? "session" : "";
    }

    // Names with numbers in them, in the order a person counts: 2 before 11.
    function naturalCompare(left, right) {
        const a = String(left).match(/\d+|\D+/g) || [];
        const b = String(right).match(/\d+|\D+/g) || [];

        for (let index = 0; index < Math.min(a.length, b.length); index++) {
            if (a[index] === b[index])
                continue;
            const bothNumbers = /^\d/.test(a[index]) && /^\d/.test(b[index]);

            return bothNumbers ? Number(a[index]) - Number(b[index]) : (a[index] < b[index] ? -1 : 1);
        }
        return a.length - b.length;
    }

    // What changes your evening first (a reboot, then a new session), then the biggest
    // changes, then by name. Keeps each update's place in the original list.
    function sorted(updates, rebootPackages, sessionPackages) {
        const restartRank = kind => kind === "reboot" ? 2 : kind === "session" ? 1 : 0;

        return (updates || []).map((update, index) => Object.assign({
                    "size": changeSize(update.oldVer, update.newVer),
                    "restart": restartKind(update.name, rebootPackages, sessionPackages),
                    "sourceIndex": index
                }, update)).sort((left, right) => restartRank(right.restart) - restartRank(left.restart) || rank(right.size) - rank(left.size) || naturalCompare(left.name, right.name));
    }

    // How many of each size: { big, new, rebuild }.
    function sizeCounts(updates) {
        const counts = {
            "big": 0,
            "new": 0,
            "rebuild": 0
        };

        (updates || []).forEach(update => counts[changeSize(update.oldVer, update.newVer)]++);
        return counts;
    }

    // Where the versions part, backed up to the start of that number: 0.3.2-3 -> 0.3.3-1
    // gives the length of "0.3.", so "3-1" is what lights up.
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

    // What the update will want afterwards. Names three at most, so the line stays a line.
    function afterwards(updates, rebootPackages, sessionPackages) {
        const names = (updates || []).map(update => update.name);
        const of = kind => names.filter(name => restartKind(name, rebootPackages, sessionPackages) === kind);
        const listed = found => found.slice(0, 3).join(", ") + (found.length > 3 ? " and " + (found.length - 3) + " more" : "");
        const reboot = of("reboot");
        const session = of("session");

        if (reboot.length > 0)
            return "Afterwards: a reboot (" + listed(reboot) + ").";
        if (session.length > 0)
            return "Afterwards: log out and back in (" + listed(session) + ").";
        return names.length > 0 ? "Nothing to restart afterwards." : "";
    }
}
