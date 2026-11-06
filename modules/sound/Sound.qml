import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../../core" as Core

// Sound devices: which output and which input are the default. One service,
// two faces: a small keyboard-first picker, and JSON for Orbit's itemsFrom.
// Volume and mute stay with the bar's volume pill.
Scope {
    id: rootSound

    required property QtObject theme
    property bool open: false
    readonly property bool panelLoaded: open || closeTimer.running
    readonly property alias service: soundService

    // Its own SoundService instance: PipeWire is one daemon, so two readers
    // agree, and the picker does not depend on the bar being alive.
    Core.SoundService {
        id: soundService
    }

    readonly property Process mixerRunner: Process {}

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-sound"

        function toggle() {
            rootSound.toggle();
        }

        function showMe() {
            rootSound.show();
        }

        function hideMe() {
            rootSound.hide();
        }

        function setOutput(id: string): string {
            return soundService.setOutput(id);
        }

        function setInput(id: string): string {
            return soundService.setInput(id);
        }

        // Orbit: "itemsFrom": { "ipc": ["qreep-sound", "orbitOutputs"] }
        function orbitOutputs(): string {
            return soundService.orbitDevices("output");
        }

        function orbitInputs(): string {
            return soundService.orbitDevices("input");
        }

        function state(): string {
            const line = device => (device.active ? "* " : "  ") + device.id + " " + device.name;

            return ["outputs:"].concat(soundService.devices("output").map(line), ["inputs:"], soundService.devices("input").map(line)).join("\n");
        }
    }

    LazyLoader {
        active: rootSound.panelLoaded

        SoundPanel {
            screen: rootSound.screenForFocusedMonitor()
            theme: rootSound.theme
            service: soundService
            panelOpen: rootSound.open

            onCloseRequested: rootSound.hide()
            onMixerRequested: {
                rootSound.hide();
                rootSound.openMixer();
            }
        }
    }

    Timer {
        id: closeTimer

        interval: rootSound.theme.modules.sound.animationDuration + 40
        repeat: false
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

    function show() {
        closeTimer.stop();
        open = true;
    }

    function hide() {
        if (!open)
            return;

        closeTimer.restart();
        open = false;
    }

    function toggle() {
        open ? hide() : show();
    }

    // The full mixer, for per-app streams and profiles. Qreep does not try.
    function openMixer() {
        mixerRunner.command = ["pavucontrol"];
        mixerRunner.startDetached();
    }
}
