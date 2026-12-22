import QtQuick

// How a full-screen page arrives and leaves: pieces are born one after another, and go
// back in reverse. The owner animates `presence` linearly from 0 to 1 (and back, faster);
// each piece asks for its own progress with its slot number, earliest first.
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_qreep_entrance.qml.
// Used by the QuestLog journal, the backup page and the doctor page.
QtObject {
    id: rootQreepEntrance

    // 0 hidden, 1 shown. Linear in time: the curves below shape it per piece.
    property real presence: 0
    // How many slots the page has. The last one starts after `spread` of the timeline.
    property int slots: 1
    property real spread: 0.45
    // True while the page closes. Arriving curves snap in and settle; played backwards
    // they would sit still for half the exit and then vanish. Leaving has its own:
    // each piece starts fading and sinking the moment it is its turn.
    property bool leaving: false

    // This slot's own 0..1, linear. Later slots start later, so they also leave first.
    function local(slot) {
        const start = slots > 1 ? spread * Math.min(slot, slots - 1) / (slots - 1) : 0;
        return Math.max(0, Math.min(1, (presence - start) / (1 - spread)));
    }

    // Opacity: quick to appear, so the motion is what you notice; steady to go.
    function shown(slot) {
        const t = local(slot);

        return leaving ? Math.pow(t, 0.8) : Math.min(1, t * 2.2);
    }

    // Size and rise: overshoots a little, like something set down.
    function born(slot) {
        const t = local(slot);
        const back = 1.4;

        return 1 + (back + 1) * Math.pow(t - 1, 3) + back * Math.pow(t - 1, 2);
    }

    function scale(slot) {
        return leaving ? 0.9 + 0.1 * local(slot) : 0.86 + 0.14 * born(slot);
    }

    // Below its place: comes up from there, and sinks back on the way out.
    function rise(slot) {
        const t = local(slot);

        return leaving ? (1 - t) * 40 : Math.pow(1 - t, 3) * 48;
    }

    // The backdrop leads on the way in and trails on the way out.
    function backdrop() {
        return Math.min(1, presence * 2.5);
    }

    // For lines that draw themselves: starts once the slot is half there; on the way
    // out it un-draws from the first moment.
    function reveal(slot) {
        if (leaving)
            return local(slot);

        const t = Math.max(0, local(slot) * 1.6 - 0.4);

        return Math.min(1, 1 - Math.pow(1 - Math.min(1, t), 2));
    }

    // A number that counts up as its slot arrives. Words stay words.
    function count(value, slot) {
        return typeof value === "number" ? Math.round(value * (leaving ? local(slot) : Math.min(1, local(slot) * 1.3))) : value;
    }
}
