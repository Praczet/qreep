import QtQuick
import QtMultimedia

// Plays the files of one pack. Several voices each, so a fast typist does not cut off the
// letter before. The only file that needs QtMultimedia: without it Platen is only silent.
Item {
    id: rootPlatenSpeaker

    // Paths, each once.
    property var files: []
    readonly property int voices: 4
    property var next: ({})

    function play(path, volume) {
        const at = files.indexOf(path);

        if (at < 0)
            return;
        const turn = next[path] || 0;
        const voice = voicesOf.objectAt(at * voices + turn);

        next[path] = (turn + 1) % voices;
        if (!voice)
            return;
        voice.volume = volume;
        voice.play();
    }

    Instantiator {
        id: voicesOf

        model: rootPlatenSpeaker.files.length * rootPlatenSpeaker.voices
        delegate: SoundEffect {
            required property int index

            source: "file://" + rootPlatenSpeaker.files[Math.floor(index / rootPlatenSpeaker.voices)].split("/").map(encodeURIComponent).join("/")
        }
    }
}
