import QtQuick
import Quickshell
import Quickshell.Io

// Says so before the disk is full, instead of letting pacman find out. Uses the
// shared sensors' df, once a minute. Limits: DiskLevels.qml.
Scope {
    id: rootDiskWatch

    required property QtObject sensors
    readonly property var disk: sensors.disks.length > 0 ? sensors.disks[0] : null

    DiskLevels {
        id: levels
    }

    // Outlives a reload, so saving a QML file does not repeat the warning.
    PersistentProperties {
        id: told

        property string level: ""
        property real at: 0

        reloadableId: "qreep-disk-watch"
    }

    Component.onCompleted: sensors.setDemand("disk-watch", ["disk"])
    onDiskChanged: check()

    function check() {
        const next = levels.level(levels.freePercent(disk), told.level);
        const tell = levels.shouldTell(next, told.level, told.at, Date.now());

        told.level = next;
        if (!tell)
            return;

        told.at = Date.now();
        notifier.command = ["notify-send", "--app-name=Qreep", "--icon=drive-harddisk-symbolic", "--urgency=" + (next === "critical" ? "critical" : "normal"), "Disk " + disk.mount + ": " + gigabytes(disk.freeBytes) + " left of " + gigabytes(disk.totalBytes), "At zero, saving files, updates and databases start to fail. To see what takes the space, run: gdu ~"];
        notifier.startDetached();
    }

    function gigabytes(bytes) {
        return (bytes / Math.pow(1024, 3)).toFixed(1) + " GB";
    }

    Process {
        id: notifier
    }
}
