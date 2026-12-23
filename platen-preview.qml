import QtQuick
import Quickshell
import "theme" as Theme
import "modules/platen" as PlatenModule

// Platen on its own, next to the running shell, for tuning the look. It saves into a scratch
// folder (~/.cache/qreep/platen-preview), never into your notes or Logseq.
//   qs -p platen-preview.qml
// Every key of Platen works, and look changes go to settings.json as usual. Extra here:
// Shift+F4 another sheet of the same paper, Shift+F9 next day, F10 new note, F11 last note, F12 journal page.
ShellRoot {
    id: rootPlatenPreview

    readonly property string scratch: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/qreep/platen-preview"
    readonly property var pt: qreepTheme.modules.platen

    Theme.QreepTheme {
        id: qreepTheme
    }

    PlatenModule.Platen {
        id: platen

        theme: qreepTheme
        ipcEnabled: false
        // Borrowed: Hyprland already has a blur rule for this name.
        layerName: "qreep-dashboard"
        extraKeys: event => rootPlatenPreview.extra(event)
        service.environment: ({
            PLATEN_DATA_DIR: rootPlatenPreview.scratch + "/data",
            PLATEN_LOGSEQ_DIR: rootPlatenPreview.scratch + "/graph"
        })

        onOpenChanged: {
            if (!open)
                quitTimer.start();
        }
    }

    // Long enough for the last draft to reach the disk.
    Timer {
        id: quitTimer

        interval: 600
        onTriggered: Qt.quit()
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", scratch + "/graph/journals"]);
        platen.show("journal", pt.journalTemplate);
    }

    function extra(event): bool {
        const view = platen.desk.view;

        switch (event.key) {
        case Qt.Key_F4:
            view.seed = Math.random() * 90;
            return true;
        case Qt.Key_F9:
            view.day = new Date(view.day.getFullYear(), view.day.getMonth(), view.day.getDate() + 1);
            return true;
        case Qt.Key_F10:
            platen.show("new", "plain");
            return true;
        case Qt.Key_F11:
            platen.show("last", "");
            return true;
        case Qt.Key_F12:
            platen.show("journal", pt.journalTemplate);
            return true;
        }
        return false;
    }
}
