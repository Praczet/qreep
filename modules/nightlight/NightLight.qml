import QtQuick
import Quickshell
import Quickshell.Io

// Night light: a remote for hyprsunset, which Hyprland starts and which keeps
// the actual state. Qreep asks it for the temperature, sets a new one, or
// switches it to identity (no colour change). Nothing is saved here; a
// restarted hyprsunset starts at its own default (6000 K).
//
// hyprsunset can be told "identity" but cannot be asked whether it is in it,
// so `off` is what Qreep did last, not something it read back.
Scope {
    id: rootNightLight

    required property QtObject theme

    readonly property QtObject nt: theme.modules.nightlight

    property int temperature: nt.neutralKelvin
    property bool off: false
    property bool available: true
    property string lastError: ""
    // Where left click goes back to after "off".
    property int lastWarm: nt.presets.warm

    // Anything below neutral and not switched off counts as on.
    readonly property bool active: available && !off && temperature < nt.neutralKelvin
    readonly property string displayText: off ? "off" : temperature + "K"
    readonly property string presetName: {
        if (off)
            return "off";
        for (const name in nt.presets) {
            if (nt.presets[name] === temperature)
                return name;
        }
        return "";
    }

    signal acknowledged

    Component.onCompleted: refresh()

    readonly property Process query: Process {
        command: ["hyprctl", "hyprsunset", "temperature"]

        stdout: StdioCollector {
            id: queryOut

            waitForEnd: true
        }

        onExited: exitCode => {
            const value = parseInt(queryOut.text.trim(), 10);

            if (exitCode !== 0 || !Number.isFinite(value)) {
                rootNightLight.available = false;
                rootNightLight.lastError = "hyprsunset did not answer (is it running?)";
                return;
            }

            rootNightLight.available = true;
            rootNightLight.lastError = "";
            rootNightLight.temperature = value;
            if (value < rootNightLight.nt.neutralKelvin)
                rootNightLight.lastWarm = value;
        }
    }

    readonly property Process setter: Process {
        stdout: StdioCollector {
            id: setterOut

            waitForEnd: true
        }

        onExited: exitCode => {
            const answer = setterOut.text.trim();

            if (exitCode !== 0 || /error|invalid|unknown/i.test(answer)) {
                rootNightLight.lastError = "hyprsunset: " + (answer || "exited " + exitCode);
                rootNightLight.refresh();
            }
        }
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-nightlight"

        function preset(name: string): string {
            return rootNightLight.applyPreset(name);
        }

        function set(kelvin: string): string {
            return rootNightLight.setTemperature(Number(kelvin));
        }

        function warmer(): string {
            return rootNightLight.nudge(-rootNightLight.nt.stepKelvin);
        }

        function cooler(): string {
            return rootNightLight.nudge(rootNightLight.nt.stepKelvin);
        }

        function toggle(): string {
            return rootNightLight.toggle();
        }

        function refresh(): string {
            rootNightLight.refresh();
            return "asked hyprsunset";
        }

        function state(): string {
            return "available=" + rootNightLight.available
                + " off=" + rootNightLight.off
                + " temperature=" + rootNightLight.temperature
                + " preset=" + (rootNightLight.presetName || "-")
                + (rootNightLight.lastError ? " error=" + rootNightLight.lastError : "");
        }

        // Orbit: "itemsFrom": { "ipc": ["qreep-nightlight", "orbitPresets"] }
        function orbitPresets(): string {
            return rootNightLight.orbitPresets();
        }
    }

    function refresh() {
        if (!query.running)
            query.running = true;
    }

    function run(args) {
        setter.running = false;
        setter.command = ["hyprctl", "hyprsunset"].concat(args);
        setter.running = true;
    }

    function setTemperature(kelvin): string {
        if (!Number.isFinite(kelvin))
            return "not a number";

        const clamped = Math.round(Math.max(nt.minKelvin, Math.min(nt.neutralKelvin, kelvin)));

        if (clamped >= nt.neutralKelvin)
            return turnOff();

        temperature = clamped;
        lastWarm = clamped;
        off = false;
        run(["temperature", String(clamped)]);
        acknowledged();
        return "night light: " + clamped + "K";
    }

    function turnOff(): string {
        off = true;
        run(["identity"]);
        acknowledged();
        return "night light: off";
    }

    function nudge(delta): string {
        return setTemperature((off ? nt.neutralKelvin : temperature) + delta);
    }

    function toggle(): string {
        return off || temperature >= nt.neutralKelvin ? setTemperature(lastWarm) : turnOff();
    }

    function applyPreset(name): string {
        const key = String(name || "").trim().toLowerCase();

        if (key === "off")
            return turnOff();
        if (nt.presets[key] === undefined)
            return "unknown preset: " + name + " (" + Object.keys(nt.presets).concat(["off"]).join(", ") + ")";
        return setTemperature(nt.presets[key]);
    }

    function orbitPresets(): string {
        const items = Object.keys(nt.presets).map(name => ({
                    name: name.charAt(0).toUpperCase() + name.slice(1) + " " + nt.presets[name] + "K",
                    text: name.charAt(0).toUpperCase() + name.slice(1, 2),
                    active: presetName === name,
                    ipc: ["qreep-nightlight", "preset", name]
                }));

        items.push({
            name: "Off",
            text: "Of",
            active: off,
            ipc: ["qreep-nightlight", "preset", "off"]
        });
        return JSON.stringify(items);
    }
}
