import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// The sheets you can put in the machine, one JSON file each. Yours live in
// ~/.config/qreep/platen/ and win over the bundled ones with the same file name.
// A saved change shows at once; a broken file keeps its last good version.
Scope {
    id: rootPlatenTemplates

    property QtObject log: null
    property string bundledFolder: Qt.resolvedUrl("templates")
    property string userFolder: "file://" + (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/qreep/platen"
    property var bundled: ({})
    property var user: ({})
    readonly property var all: Object.assign({}, bundled, user)
    readonly property var names: Object.keys(all).sort()
    property string error: ""

    function named(name): var {
        return all[name] || all.plain || {};
    }

    function put(own, name, value) {
        const next = Object.assign({}, own ? user : bundled);

        if (value === null)
            delete next[name];
        else
            next[name] = value;
        if (own)
            user = next;
        else
            bundled = next;
    }

    function read(own, name, path, text) {
        try {
            const value = JSON.parse(text);

            if (value === null || typeof value !== "object" || Array.isArray(value))
                throw new Error("the file must hold one { } object");
            put(own, name, value);
            error = "";
        } catch (problem) {
            error = "Platen template " + path + " is not valid JSON (" + problem.message + "). Fix the file and save it; until then the last good version is used.";
            if (log)
                log.warn(error);
            else
                console.warn(error);
        }
    }

    component Folder: Instantiator {
        id: folder

        required property bool own
        required property string url

        model: FolderListModel {
            folder: folder.url
            nameFilters: ["*.json"]
            showDirs: false
        }
        delegate: FileView {
            required property string fileBaseName
            required property string filePath
            // Asked for a folder that does not exist, FolderListModel lists another one.
            readonly property bool ours: filePath.startsWith(decodeURIComponent(folder.url.replace("file://", "")) + "/")

            path: ours ? filePath : ""
            watchChanges: true
            onFileChanged: reload()
            onLoaded: rootPlatenTemplates.read(folder.own, fileBaseName, filePath, text())
            Component.onDestruction: {
                if (ours)
                    rootPlatenTemplates.put(folder.own, fileBaseName, null);
            }
        }
    }

    Folder {
        own: false
        url: rootPlatenTemplates.bundledFolder
    }
    Folder {
        own: true
        url: rootPlatenTemplates.userFolder
    }
}
