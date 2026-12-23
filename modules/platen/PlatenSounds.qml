import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// The noise of the machine, from the keyboard packs of wayvibes (the Mechvibes format): the
// ones that are all WAV files. A pack says which file belongs to which key.
Scope {
    id: rootPlatenSounds

    required property QtObject pt
    // Something is open that types.
    property bool active: false
    property string folder: Quickshell.env("HOME") + "/.wayvibes/keyboard"
    // name -> { key code: path }
    property var packs: ({})
    readonly property var names: Object.keys(packs).sort()
    // The chosen pack, or the first typewriter there is.
    readonly property string pack: packs[pt.soundPack] ? pt.soundPack : names.find(name => /typewriter|olympia|royal|remington|underwood/i.test(name)) || ""
    readonly property var keys: packs[pack] || ({})
    readonly property bool ready: active && pt.sound === "typewriter" && pack.length > 0 && speaker.status === Loader.Ready

    // Linux key codes, which these packs use too.
    readonly property int letterKey: 30

    // loudness: 0 to 1, for one that is further away than the others.
    function play(code, loudness) {
        if (!ready)
            return;
        // No two strikes are equally hard.
        speaker.item.play(keys[code] || keys[letterKey], pt.soundVolume / 100 * loudness * (0.82 + Math.random() * 0.18));
    }

    function read(name, path, text) {
        let pack = null;

        try {
            pack = JSON.parse(text);
        } catch (problem) {
            console.warn("Platen: the sound pack " + path + "/config.json is not valid JSON (" + problem.message + "), so it is left out.");
        }
        const next = Object.assign({}, packs);
        const files = Object.entries(pack && pack.defines || {}).filter(entry => typeof entry[1] === "string");

        delete next[name];
        if (files.length > 0 && files.every(entry => /^[^\/]+\.wav$/i.test(entry[1]))) {
            next[name] = {};
            for (const entry of files)
                next[name][entry[0]] = path + "/" + entry[1];
        }
        packs = next;
    }

    Loader {
        id: speaker

        active: rootPlatenSounds.active && rootPlatenSounds.pt.sound === "typewriter" && rootPlatenSounds.pack.length > 0
        source: "PlatenSpeaker.qml"
    }

    Binding {
        target: speaker.item
        property: "files"
        value: Array.from(new Set(Object.values(rootPlatenSounds.keys)))
        when: speaker.status === Loader.Ready
    }

    Instantiator {
        model: FolderListModel {
            folder: "file://" + rootPlatenSounds.folder
            showFiles: false
        }
        delegate: FileView {
            required property string fileName
            required property string filePath

            // Asked for a folder that does not exist, FolderListModel lists another one.
            path: filePath.startsWith(rootPlatenSounds.folder + "/") ? filePath + "/config.json" : ""
            printErrors: false
            onLoaded: rootPlatenSounds.read(fileName, filePath, text())
        }
    }
}
