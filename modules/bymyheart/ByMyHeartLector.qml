import QtQuick
import Quickshell.Io

// Reads the steps of a passage, one file after another.
//   listen    he reads
//   echo      he reads a step, then leaves you time to say it back
//   together  after a short count-in he reads on and you speak with him
QtObject {
    id: rootByMyHeartLector

    property var steps: []
    // The title's audio, said before the first step; empty when it is not due.
    property string opening: ""
    property real speed: 1
    property string mode: ""
    property int step: -1
    readonly property bool sayingTitle: active && step === -1 && phase !== "count"
    // "count" (count-in), "speak", "yours" (your turn) or "" (silent)
    property string phase: ""
    property int countdown: 0
    readonly property bool active: mode.length > 0

    property real startedAt: 0
    property string single: ""
    property string pending: ""

    property Process player: Process {
        onExited: {
            // Something else was asked for meanwhile, or this was only a word.
            if (rootByMyHeartLector.pending.length > 0) {
                Qt.callLater(rootByMyHeartLector.startPending);
                return;
            }
            if (rootByMyHeartLector.phase !== "speak")
                return;
            if (rootByMyHeartLector.mode === "echo") {
                rootByMyHeartLector.phase = "yours";
                // His time and a bit: you have to remember it first.
                pause.interval = (Date.now() - rootByMyHeartLector.startedAt) * 1.25 + 900;
            } else {
                rootByMyHeartLector.phase = "breath";
                pause.interval = 260;
            }
            pause.restart();
        }
    }

    readonly property alias pauseLength: pause.interval

    property Timer pause: Timer {
        id: pause

        onTriggered: {
            if (rootByMyHeartLector.phase === "count" && rootByMyHeartLector.countdown > 1) {
                rootByMyHeartLector.countdown -= 1;
                pause.restart();
                return;
            }
            rootByMyHeartLector.sayStep(rootByMyHeartLector.phase === "count" ? rootByMyHeartLector.step : rootByMyHeartLector.step + 1);
        }
    }

    function start(wanted, from) {
        stop();
        mode = wanted;
        step = from === 0 && opening.length > 0 ? -1 : from;
        if (wanted === "together") {
            phase = "count";
            countdown = 3;
            pause.interval = 700;
            pause.restart();
        } else {
            sayStep(step);
        }
    }

    function sayStep(wanted) {
        if (wanted < 0) {
            phase = "speak";
            play(opening);
            return;
        }
        let index = wanted;
        // Code and tables are for the eyes.
        while (index < steps.length && steps[index].silent)
            index += 1;
        const audio = index < steps.length ? steps[index].audio : "";

        if (!audio) {
            stop();
            return;
        }
        step = index;
        phase = "speak";
        play(audio);
    }

    // A word, or one step alone.
    function sayOnce(audio) {
        stop();
        play(audio);
    }

    function play(audio) {
        pending = audio;
        if (player.running)
            player.signal(15);
        else
            startPending();
    }

    function startPending() {
        if (pending.length === 0 || player.running)
            return;
        player.command = ["mpv", "--no-config", "--no-video", "--really-quiet", "--speed=" + speed.toFixed(2), pending];
        pending = "";
        startedAt = Date.now();
        player.running = true;
    }

    function stop() {
        mode = "";
        phase = "";
        step = -1;
        pending = "";
        pause.stop();
        if (player.running)
            player.signal(15);
    }
}
