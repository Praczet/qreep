import QtQuick
import Quickshell
import Quickshell.Io

// Displays controller: IPC, open state, the service, and lazy surfaces.
Scope {
    id: rootDisplays

    required property QtObject theme
    property bool open: false
    readonly property alias service: displaysService

    DisplaysService {
        id: displaysService

        theme: rootDisplays.theme
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-displays"

        function toggle() {
            rootDisplays.toggle();
        }

        function showMe() {
            rootDisplays.show();
        }

        function hideMe() {
            rootDisplays.hide();
        }

        function refresh() {
            displaysService.refresh();
        }

        // A profile for the connected screens, by name, or "built-in".
        function activate(name: string): string {
            return displaysService.activateProfile(name);
        }

        function next(): string {
            return displaysService.nextProfile();
        }

        function orbitProfiles(): string {
            return displaysService.orbitProfiles();
        }

        // Show the big name card on one monitor, by port name.
        function identify(name: string) {
            displaysService.identify(name);
        }

        // The way out of the countdown if the mouse is having a bad day.
        function keep() {
            displaysService.keep();
        }

        function revert() {
            displaysService.revert();
        }

        function state(): string {
            return "open=" + rootDisplays.open
                + " monitors=" + displaysService.monitors.map(monitor => monitor.name + (monitor.enabled ? "" : "(off)")).join(",")
                + " dirty=" + displaysService.dirty
                + " confirming=" + displaysService.confirming
                + " profile=" + (displaysService.activeLayout ? displaysService.activeLayout.name : (displaysService.profile || "-") + " (built-in)")
                + " saved=" + displaysService.scopeLayouts.length
                + " error=" + (displaysService.errorText || "-");
        }
    }

    LazyLoader {
        active: rootDisplays.open

        DisplaysPanel {
            theme: rootDisplays.theme
            service: displaysService

            onCloseRequested: rootDisplays.hide()
        }
    }

    LazyLoader {
        active: displaysService.confirming

        DisplaysConfirm {
            theme: rootDisplays.theme
            service: displaysService
        }
    }

    LazyLoader {
        active: displaysService.identifyName.length > 0

        DisplaysIdentify {
            theme: rootDisplays.theme
            service: displaysService
        }
    }

    function show() {
        // A window opened fresh starts from reality, not yesterday's draft.
        if (!displaysService.confirming)
            displaysService.draft = [];

        displaysService.refresh();
        open = true;
    }

    function hide() {
        open = false;
    }

    function toggle() {
        if (open)
            hide();
        else
            show();
    }
}
