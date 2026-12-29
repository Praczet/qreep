import QtQuick

// Between two views: static, as if somebody changed the channel. It grows over the old
// view, covers all of it, says `swap` when nobody can see, and dies down over the new one.
Item {
    id: rootCityStatic

    required property QtObject ct
    // What is on now, for the corner.
    property string channel
    // Seen now and then, for a blink.
    property var whispers: ["THIS IS NOT THE CITY EITHER", "WHO HAS THE REMOTE?", "PLEASE DO NOT LOOK BETWEEN", "YOU WERE HERE BEFORE", "NEITHER IS REAL"]
    property string whisper
    property int turn: 0
    // 0 nothing, 1 only static.
    property real noise: 0
    // How far the view under it is torn aside.
    property real tear: 0
    readonly property bool running: change.running || fade.running

    signal swap

    visible: noise > 0

    Rectangle {
        anchors.fill: parent
        color: "#050706"
        opacity: rootCityStatic.noise
    }

    Item {
        anchors.fill: parent
        opacity: 0.25 * rootCityStatic.noise + 0.25 * Math.sqrt(rootCityStatic.noise)
        clip: true

        Image {
            id: grain

            // Three pixels to a grain, and larger than the page by one tile to move in.
            width: parent.width / 3 + 160
            height: parent.height / 3 + 160
            scale: 3
            transformOrigin: Item.TopLeft
            source: "static.png"
            fillMode: Image.Tile
            smooth: false
        }
    }

    // Lines the signal lost.
    Repeater {
        id: lost

        model: 6

        Rectangle {
            required property int index

            property real at: 0

            y: at * rootCityStatic.height
            width: rootCityStatic.width
            height: 2 + index * 4
            color: Qt.alpha(rootCityStatic.ct.textColor, 0.12)
            opacity: rootCityStatic.noise
        }
    }

    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 60
        visible: rootCityStatic.noise > 0.5
        text: rootCityStatic.channel
        color: "#d8ffe2"
        font.family: "monospace"
        font.weight: Font.Bold
        font.pixelSize: 44
    }

    Text {
        anchors.centerIn: parent
        visible: rootCityStatic.noise > 0.95 && text.length > 0
        text: rootCityStatic.whisper
        color: "#d8ffe2"
        opacity: 0.75
        font.family: "monospace"
        font.pixelSize: 24
        font.letterSpacing: 6
    }

    Timer {
        interval: 40
        repeat: true
        running: rootCityStatic.noise > 0
        triggeredOnStart: true
        onTriggered: {
            grain.x = -Math.floor(Math.random() * 160) * 3;
            grain.y = -Math.floor(Math.random() * 160) * 3;
            rootCityStatic.tear = Math.random() < 0.6 ? (Math.random() - 0.5) * 140 * rootCityStatic.noise : 0;
            for (let line = 0; line < lost.count; line++)
                if (Math.random() < 0.4)
                    lost.itemAt(line).at = Math.random();
        }
    }

    SequentialAnimation {
        id: change

        NumberAnimation {
            target: rootCityStatic
            property: "noise"
            to: 0.3
            duration: 130
        }

        NumberAnimation {
            target: rootCityStatic
            property: "noise"
            to: 1
            duration: 110
        }

        ScriptAction {
            script: rootCityStatic.swap()
        }

        PauseAnimation {
            duration: 340
        }

        ScriptAction {
            script: fade.start()
        }
    }

    SequentialAnimation {
        id: fade

        onStopped: rootCityStatic.tear = 0

        NumberAnimation {
            target: rootCityStatic
            property: "noise"
            to: 0.35
            duration: 130
        }

        NumberAnimation {
            target: rootCityStatic
            property: "noise"
            to: 0
            duration: 420
            easing.type: Easing.OutQuad
        }
    }

    function play() {
        if (running)
            return;
        whisper = turn % 2 === 1 ? whispers[Math.floor(Math.random() * whispers.length)] : "";
        turn++;
        change.start();
    }

    // The view has changed already: only the end of it.
    function late() {
        if (running)
            return;
        whisper = "";
        noise = 1;
        fade.start();
    }
}
