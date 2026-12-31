import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Places controller: IPC, open state, the service, and a lazy window or full-screen
// page, for whichever monitor has focus when it opens.
Scope {
    id: rootPlaces

    required property QtObject theme
    // KIP controller: todos open through Kip.runAction (Logseq page naming,
    // cold-start handling) instead of a second copy of that logic.
    property QtObject kipController: null
    // The quests on a project page, and the journal behind them.
    property QtObject questLogController: null
    property bool open: false
    property var targetScreen: null
    readonly property string mode: theme.modules.places.mode
    readonly property bool panelLoaded: open || closeTimer.running
    readonly property alias service: placesService

    PlacesService {
        id: placesService

        theme: rootPlaces.theme
        panelActive: rootPlaces.open
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-places"

        function toggle() {
            rootPlaces.toggle();
        }

        function showMe() {
            rootPlaces.show();
        }

        function hideMe() {
            rootPlaces.hide();
        }

        function toggleMode() {
            rootPlaces.toggleMode();
        }

        function refresh() {
            placesService.refresh(true);
        }

        // Open with the filter typed, e.g. "qreep".
        function showWith(text: string) {
            rootPlaces.show(text);
        }

        // Open with one project selected, by its config id.
        function showProject(id: string) {
            rootPlaces.showProject(id);
        }

        function state(): string {
            const selected = placesService.selected;

            return "open=" + rootPlaces.open
                + " mode=" + rootPlaces.mode
                + " projects=" + placesService.projects.length
                + " shown=" + placesService.filtered.length
                + " selected=" + (selected ? selected.id : "-")
                + " config=" + (placesService.configError || "ok");
        }
    }

    LazyLoader {
        active: rootPlaces.panelLoaded && rootPlaces.mode === "window"

        PlacesWindow {
            targetScreen: rootPlaces.targetScreen
            theme: rootPlaces.theme
            service: placesService
            panelOpen: rootPlaces.open
            kipController: rootPlaces.kipController
            questLogController: rootPlaces.questLogController

            onCloseRequested: rootPlaces.hide()
            onOpenRequested: rootPlaces.show()
            onModeToggleRequested: rootPlaces.toggleMode()
        }
    }

    LazyLoader {
        active: rootPlaces.panelLoaded && rootPlaces.mode === "page"

        PlacesPanel {
            screen: rootPlaces.targetScreen
            theme: rootPlaces.theme
            service: placesService
            panelOpen: rootPlaces.open
            kipController: rootPlaces.kipController
            questLogController: rootPlaces.questLogController

            onCloseRequested: rootPlaces.hide()
            onOpenRequested: rootPlaces.show()
            onModeToggleRequested: rootPlaces.toggleMode()
        }
    }

    Timer {
        id: refreshTimer

        interval: rootPlaces.theme.modules.places.animationDuration + 60
        repeat: false
        onTriggered: placesService.refresh(false)
    }

    Timer {
        id: closeTimer

        interval: (rootPlaces.mode === "page" ? rootPlaces.theme.modules.places.pageFadeDuration : rootPlaces.theme.modules.places.animationDuration) + 40
        repeat: false
    }

    // Where it was closed, unless there is something to look for.
    function show(query) {
        if (!panelLoaded)
            targetScreen = screenForFocusedMonitor();

        closeTimer.stop();
        if (query)
            placesService.setQuery(query);
        else if (!open)
            placesService.selectLast();
        open = true;
        // Open on what Places already knows; refresh once the open animation
        // is done, so git, todos, folders and ssh checks never compete with it.
        refreshTimer.restart();
    }

    function showProject(id) {
        show();
        placesService.selectProject(id);
    }

    function hide() {
        if (!open)
            return;

        closeTimer.restart();
        open = false;
    }

    function toggle() {
        if (open)
            hide();
        else
            show();
    }

    // Window is the default, so going back to it drops the key. The service keeps the
    // filter and the selected project across the swap.
    function toggleMode() {
        closeTimer.stop();
        targetScreen = screenForFocusedMonitor();
        if (mode === "window")
            theme.config.set("places.mode", "page");
        else
            theme.config.unset("places.mode");
    }

    function screenForFocusedMonitor() {
        const monitor = Hyprland.focusedMonitor;

        if (monitor) {
            for (let index = 0; index < Quickshell.screens.length; index++) {
                const candidate = Quickshell.screens[index];

                if (candidate && candidate.name === monitor.name)
                    return candidate;
            }
        }

        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }
}
