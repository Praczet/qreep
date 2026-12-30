import QtQuick

// The audio choices of a recording. No Quickshell in here: tests/tst_record_audio.qml.
QtObject {
    id: rootRecordAudio

    // `device` is a PulseAudio name that follows the current output or input.
    readonly property var choices: [
        { id: "off", label: "Off", said: "no sound", device: "" },
        { id: "desktop", label: "What I hear", said: "with what you hear", device: "@DEFAULT_MONITOR@" },
        { id: "mic", label: "Microphone", said: "with the microphone", device: "@DEFAULT_SOURCE@" }
    ]

    function choice(id) {
        return choices.find(entry => entry.id === id) || choices[0];
    }

    // "on" is what the microphone was called while audio was a switch.
    function normalize(value) {
        const text = String(value || "").trim().toLowerCase();

        return text === "on" ? "mic" : choice(text).id;
    }

    // From the state file, old or new.
    function stored(payload) {
        return payload.audio !== undefined ? normalize(payload.audio) : payload.audioEnabled ? "mic" : "off";
    }

    function next(id) {
        return choices[(choices.indexOf(choice(id)) + 1) % choices.length].id;
    }

    // What wf-recorder gets; empty for a silent recording.
    function argument(id) {
        const device = choice(id).device;

        return device.length > 0 ? "--audio=" + device : "";
    }
}
