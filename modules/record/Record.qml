import QtQuick as QQ
import QtQml
import Quickshell
import Quickshell.Io

Scope {
    id: rootRecord

    required property QtObject theme
    property var osd: null
    property bool open: false
    readonly property bool panelLoaded: open || closeTimer.running
    readonly property alias service: recordService

    RecordService {
        id: recordService

        osd: rootRecord.osd
    }

    Connections {
        target: recordService

        function onStarted() {
            rootRecord.hide();
        }

        function onStopped(savedPath) {
            recordService.notifySaved(savedPath);
        }
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-record"

        function toggle() {
            rootRecord.toggle();
        }

        function showMe() {
            rootRecord.show();
        }

        function hideMe() {
            rootRecord.hide();
        }

        function start(mode: string) {
            return recordService.requestStart(mode);
        }

        function stop() {
            return recordService.stop();
        }

        function discard() {
            return recordService.discard();
        }

        function setAudio(value: string) {
            return recordService.setAudio(value);
        }

        function state(): string {
            return "recording=" + recordService.recording
                + " picking=" + (recordService.starting && !recordService.recording)
                + " mode=" + recordService.mode
                + " audio=" + (recordService.audioEnabled ? "on" : "off")
                + " elapsed=" + recordService.displayText
                + " file=" + (recordService.recording ? recordService.filePath : "");
        }
    }

    LazyLoader {
        active: rootRecord.panelLoaded

        RecordPanel {
            theme: rootRecord.theme
            service: recordService
            initialMode: "region"

            onAccepted: mode => {
                // Close first: the layer surface must unmap before slurp draws.
                rootRecord.hide();
                recordService.requestStart(mode);
            }
            onCancelled: rootRecord.hide()
        }
    }

    Timer {
        id: closeTimer

        interval: rootRecord.theme.modules.record.animationDuration + 40
        repeat: false
    }

    function show() {
        if (recordService.recording || recordService.starting)
            return;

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
        // While a pick waits on screen, toggle is the way out of it; the
        // panel cannot open over a live pick anyway.
        if (recordService.recording || recordService.starting) {
            recordService.stop();
        } else if (open) {
            hide();
        } else {
            show();
        }
    }
}
