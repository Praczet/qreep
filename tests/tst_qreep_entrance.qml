import QtQuick
import QtTest
import "../components"

TestCase {
    name: "QreepEntrance"

    QreepEntrance {
        id: entrance

        slots: 5
        spread: 0.4
    }

    function test_hidden_and_shown_ends() {
        entrance.presence = 0;
        compare(entrance.local(0), 0);
        compare(entrance.shown(4), 0);
        compare(entrance.backdrop(), 0);
        entrance.presence = 1;
        for (let slot = 0; slot < 5; slot++) {
            compare(entrance.local(slot), 1);
            fuzzyCompare(entrance.scale(slot), 1, 1e-9);
            fuzzyCompare(entrance.rise(slot), 0, 1e-9);
            compare(entrance.reveal(slot), 1);
        }
    }

    function test_later_slots_start_later_and_leave_first() {
        entrance.presence = 0.3;
        verify(entrance.local(0) > entrance.local(2));
        verify(entrance.local(2) > entrance.local(4) || entrance.local(4) === 0);
        compare(entrance.local(4), 0);
    }

    function test_born_overshoots_on_the_way() {
        let most = 0;

        for (let step = 0; step <= 100; step++) {
            entrance.presence = step / 100;
            most = Math.max(most, entrance.born(0));
        }
        verify(most > 1.05);
        verify(most < 1.25);
    }

    function test_count_up_leaves_words_alone() {
        entrance.presence = 0;
        compare(entrance.count(26, 0), 0);
        compare(entrance.count("today", 0), "today");
        entrance.presence = 1;
        compare(entrance.count(26, 0), 26);
    }

    // The bug this exists for: leaving must move at once, not sit still for half the exit.
    function test_leaving_moves_from_the_first_moment() {
        entrance.leaving = true;
        entrance.presence = 0.95;
        verify(entrance.shown(4) < 1);
        verify(entrance.scale(4) < 1);
        verify(entrance.rise(4) > 0);
        verify(entrance.reveal(4) < 1);
        entrance.presence = 1;
        compare(entrance.shown(4), 1);
        compare(entrance.scale(4), 1);
        entrance.leaving = false;
    }

    function test_one_slot_does_not_divide_by_zero() {
        entrance.slots = 1;
        entrance.presence = 0.5;
        verify(entrance.local(3) > 0);
        entrance.slots = 5;
    }
}
