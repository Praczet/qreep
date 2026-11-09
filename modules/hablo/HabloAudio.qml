import QtQuick
import Quickshell
import Quickshell.Io

// Plays the files scripts/q-hablo-audio made. They are all normal speed; the
// speed is only ever a playback setting, so changing it regenerates nothing.
QtObject {
    id: rootHabloAudio

    required property QtObject st
    required property QtObject config
    property var pack: null
    property var playerCommand: ["mpv", "--no-video", "--really-quiet"]
    property string audioRoot: Quickshell.env("HOME") + "/Data/qreep/q-hablo/data/audio"

    property string lastText: ""
    property string pendingText: ""
    property bool interrupted: false
    // The last file would not play, which so far means it was never generated.
    property bool missing: false

    readonly property int speed: st.audioSpeed
    readonly property int slower: st.audioSlower

    readonly property Process player: Process {
        onExited: exitCode => {
            if (!rootHabloAudio.interrupted)
                rootHabloAudio.missing = exitCode !== 0;

            rootHabloAudio.interrupted = false;

            if (rootHabloAudio.pendingText.length > 0)
                Qt.callLater(rootHabloAudio.startPending);
        }
    }

    function pathFor(text) {
        const language = pack && pack.language ? pack.language : "";
        const voice = pack && pack.tts ? pack.tts.voice : "";

        return audioRoot + "/" + language + "/" + voice + "/" + Qt.md5(text) + ".ogg";
    }

    // A new word cuts off the old one rather than queueing behind it.
    function say(text) {
        if (!text)
            return;

        lastText = text;
        pendingText = text;

        if (player.running) {
            interrupted = true;
            player.signal(15);
        } else {
            startPending();
        }
    }

    function startPending() {
        if (player.running || pendingText.length === 0)
            return;

        player.command = playerCommand.concat(["--speed=" + (speed / 100).toFixed(2), pathFor(pendingText)]);
        pendingText = "";
        player.running = true;
    }

    function store(key, value, fallback) {
        if (value === fallback)
            config.unset(key);
        else
            config.set(key, value);
    }

    // Percent. Says the last word again, so you hear what you just chose.
    function setSpeed(percent) {
        const value = Math.max(st.audioMinSpeed, Math.min(st.audioMaxSpeed, percent));

        if (value < 100)
            store("hablo.audio.slower", value, st.audioDefaultSlower);

        store("hablo.audio.speed", value, st.audioDefaultSpeed);
        say(lastText);
    }

    function toggleSlower() {
        setSpeed(speed === 100 ? slower : 100);
    }
}
