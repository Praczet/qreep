import QtQuick

// The text on its drum. The passage you learn is in front, the one before rolls away
// over the top, the next one waits below. Going to another passage turns the drum.
Item {
    id: rootByMyHeartCylinder

    required property QtObject st
    required property QtObject cues
    property var text: null
    property int passage: 0
    property int stage: 0
    property int round: 0
    property int at: 0
    property int cursor: -1
    property int spokenStep: -1
    // The step whose picture is chosen, and the room left of the text for pictures.
    property int chosen: -1
    property int gutter: 0
    property var revealed: ({})

    readonly property int count: text ? text.passages.length : 0
    property real turn: passage
    // Natural heights, filled in as passages are made.
    property var heights: []
    readonly property real frontHeight: heights[passage] || 0
    // A passage taller than the flat part is rolled through it.
    readonly property real tallest: height - st.drumEdge * 2
    readonly property real slack: Math.max(0, (frontHeight - tallest) / 2)
    // Where the roll is going; `pan` glides after it, so quick notches add up.
    property real panGoal: 0
    property real pan: panGoal
    property real wheel: 0

    signal wordClicked(int index, string word, Item item)
    signal passagePicked(int index)
    signal picturePicked(int step)

    clip: true

    Behavior on turn {
        // Opening a text is not a journey.
        enabled: rootByMyHeartCylinder.text !== null

        NumberAnimation {
            duration: rootByMyHeartCylinder.st.turnDuration
            easing.type: Easing.OutBack
            easing.overshoot: 0.7
        }
    }

    Behavior on pan {
        NumberAnimation {
            duration: 420
            easing.type: Easing.OutCubic
        }
    }

    onPassageChanged: panGoal = slack
    onSlackChanged: panGoal = slack
    onAtChanged: follow(at)
    onSpokenStepChanged: follow(spokenStep)
    onChosenChanged: follow(chosen)

    // The small round picture of a step of the passage in front, or null.
    function roundOf(step) {
        return passages.itemAt(passage)?.item?.roundOf(step) ?? null;
    }

    // Keeps the step you are at on the flat part. `pan` is +slack at the first row.
    function follow(step) {
        const item = passages.itemAt(passage)?.item;

        if (slack === 0 || !item || step < 0)
            return;
        panGoal = Math.max(-slack, Math.min(slack, frontHeight / 2 - item.stepMiddle(step)));
    }

    // The wheel, from anywhere on the page. First through a tall passage, then on to the
    // next one. A touchpad sends a stream, so one swipe turns the drum once.
    function scroll(delta, smooth) {
        if (delta === 0 || (smooth && settle.running))
            return;
        if (slack > 0 && (delta < 0 ? panGoal > -slack : panGoal < slack)) {
            panGoal = Math.max(-slack, Math.min(slack, panGoal + delta * 0.8));
            wheel = 0;
            // The rest of this swipe stops at the edge.
            if (smooth && Math.abs(panGoal) === slack)
                settle.restart();
            return;
        }
        // Turning back starts from nothing.
        wheel = wheel * delta < 0 ? delta : wheel + delta;
        if (Math.abs(wheel) >= 120) {
            passagePicked(passage - Math.sign(wheel));
            wheel = 0;
            if (smooth)
                settle.restart();
        }
    }

    Timer {
        id: settle

        interval: rootByMyHeartCylinder.st.turnDuration
    }

    function measured(index, value) {
        if (heights[index] === value)
            return;
        const next = heights.slice();

        while (next.length < count)
            next.push(0);
        next[index] = value;
        heights = next;
    }

    onTextChanged: {
        if (heights.length !== count)
            heights = Array(count).fill(0);
    }

    ByMyHeartDrum {
        id: shape

        half: rootByMyHeartCylinder.height / 2
        roundest: rootByMyHeartCylinder.st.drumRadius
        flat: {
            const base = Math.max(0, Math.min(rootByMyHeartCylinder.count - 1, Math.floor(rootByMyHeartCylinder.turn)));
            const part = Math.max(0, Math.min(1, rootByMyHeartCylinder.turn - base));
            const front = index => Math.min(rootByMyHeartCylinder.tallest, rootByMyHeartCylinder.heights[index] || 0) / 2;

            return front(base) * (1 - part) + front(Math.min(rootByMyHeartCylinder.count - 1, base + 1)) * part;
        }
    }

    Repeater {
        id: passages

        // The number, so a sentence that just got its audio does not rebuild the drum.
        model: rootByMyHeartCylinder.count

        Loader {
            id: slot

            required property int index
            readonly property bool front: index === rootByMyHeartCylinder.passage

            x: rootByMyHeartCylinder.gutter
            width: rootByMyHeartCylinder.width - rootByMyHeartCylinder.gutter
            active: Math.abs(index - rootByMyHeartCylinder.passage) <= 1 || Math.abs(index - rootByMyHeartCylinder.turn) <= 1.2
            asynchronous: !front
            z: front ? 1 : 0

            sourceComponent: ByMyHeartPassage {
                width: slot.width
                st: rootByMyHeartCylinder.st
                cues: rootByMyHeartCylinder.cues
                steps: rootByMyHeartCylinder.text ? rootByMyHeartCylinder.text.passages[slot.index] || [] : []
                reading: rootByMyHeartCylinder.text ? rootByMyHeartCylinder.text.reading === true : false
                verseText: rootByMyHeartCylinder.text ? rootByMyHeartCylinder.text.verse === true : false
                // What you said is a cue and stays readable. What comes next is not given away.
                stage: slot.index < rootByMyHeartCylinder.passage ? 0 : rootByMyHeartCylinder.stage
                round: rootByMyHeartCylinder.round
                cursor: slot.front ? rootByMyHeartCylinder.cursor : -1
                spokenStep: slot.front ? rootByMyHeartCylinder.spokenStep : -1
                revealed: slot.front ? rootByMyHeartCylinder.revealed : ({})
                front: slot.front
                // While the drum turns they are only small.
                calm: slot.front && Math.abs(slot.index - rootByMyHeartCylinder.turn) < 0.04
                chosen: slot.front ? rootByMyHeartCylinder.chosen : -1
                drum: shape
                view: rootByMyHeartCylinder.height / 2
                middle: shape.middle(slot.index, rootByMyHeartCylinder.turn, rootByMyHeartCylinder.heights, rootByMyHeartCylinder.st.passageGap) + rootByMyHeartCylinder.pan
                light: 0.55 + 0.45 * Math.max(0, 1 - Math.abs(slot.index - rootByMyHeartCylinder.turn))

                onImplicitHeightChanged: rootByMyHeartCylinder.measured(slot.index, implicitHeight)
                Component.onCompleted: rootByMyHeartCylinder.measured(slot.index, implicitHeight)
                onPictureClicked: step => {
                    if (slot.front)
                        rootByMyHeartCylinder.picturePicked(step);
                    else
                        rootByMyHeartCylinder.passagePicked(slot.index);
                }
                onWordClicked: (index, word, item) => {
                    if (slot.front)
                        rootByMyHeartCylinder.wordClicked(index, word, item);
                    else
                        rootByMyHeartCylinder.passagePicked(slot.index);
                }
            }
        }
    }
}
