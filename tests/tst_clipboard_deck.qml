import QtQuick
import QtTest
import "../modules/clipboard/ClipboardDeck.js" as Deck

TestCase {
    name: "ClipboardDeck"

    readonly property var options: ({
            width: 1600,
            cardWidth: 200,
            margin: 40,
            focus: 0.3,
            shrink: 0.1,
            minScale: 0.5,
            overlap: 0.55,
            gap: 24,
            sink: 2,
            maxSink: 40,
            tilt: 2,
            maxTilt: 10,
            fadeFrom: 6,
            fadeTo: 10
        })

    function test_empty() {
        compare(Deck.layout(0, 0, options).length, 0);
    }

    function test_selected_is_biggest_and_highest() {
        const cards = Deck.layout(20, 5, options);

        compare(cards[5].scale, 1);
        compare(cards[5].y, 0);
        compare(cards[5].rotation, 0);
        verify(cards[4].scale < 1 && cards[6].scale < 1);
        verify(cards[9].y > cards[6].y);
        verify(cards[4].rotation < 0 && cards[6].rotation > 0);
    }

    function test_in_order_left_to_right() {
        const cards = Deck.layout(20, 7, options);

        for (let index = 1; index < cards.length; index++)
            verify(cards[index].x > cards[index - 1].x, "card " + index);
    }

    function test_no_gap_on_the_left() {
        const cards = Deck.layout(30, 0, options);

        fuzzyCompare(cards[0].x - options.cardWidth / 2, options.margin, 0.01);
    }

    function test_short_deck_is_centred() {
        const cards = Deck.layout(2, 0, options);
        const left = cards[0].x - options.cardWidth * cards[0].scale / 2;
        const right = cards[1].x + options.cardWidth * cards[1].scale / 2;

        fuzzyCompare((left + right) / 2, options.width / 2, 0.01);
    }

    function test_far_cards_fade() {
        const cards = Deck.layout(30, 0, options);

        compare(cards[6].opacity, 1);
        verify(cards[8].opacity > 0 && cards[8].opacity < 1);
        compare(cards[12].opacity, 0);
    }

    function test_age_data() {
        const now = new Date(2026, 11, 22, 18, 0).getTime();

        return [
            { tag: "nothing", at: 0, now: now, text: "" },
            { tag: "now", at: now - 20000, now: now, text: "just now" },
            { tag: "minutes", at: now - 12 * 60000, now: now, text: "12 min ago" },
            { tag: "hours", at: now - 3 * 3600000, now: now, text: "3 h ago" },
            { tag: "yesterday", at: new Date(2026, 11, 21, 23, 0).getTime(), now: now, text: "yesterday" },
            { tag: "days", at: new Date(2026, 11, 18, 9, 0).getTime(), now: now, text: "4 days ago" }
        ];
    }

    function test_age(data) {
        compare(Deck.age(data.at, data.now), data.text);
    }

    function test_stretch() {
        const now = new Date(2026, 11, 22, 18, 0).getTime();

        compare(Deck.stretch({ pinHash: "abc", copiedAt: now }, now), "pinned");
        compare(Deck.stretch({ pinHash: "", copiedAt: now - 60000 }, now), "now");
        compare(Deck.stretch({ pinHash: "", copiedAt: now - 3 * 3600000 }, now), "today");
        compare(Deck.stretch({ pinHash: "", copiedAt: new Date(2026, 11, 21, 9, 0).getTime() }, now), "yesterday");
        compare(Deck.stretch({ pinHash: "", copiedAt: new Date(2026, 11, 18, 9, 0).getTime() }, now), "this week");
        compare(Deck.stretch({ pinHash: "", copiedAt: new Date(2026, 10, 1, 9, 0).getTime() }, now), "earlier");
        compare(Deck.stretch({ pinHash: "", copiedAt: 0 }, now), "");
    }

    function test_parse_time() {
        compare(Deck.parseTime("2026-12-22T16:05:25Z"), Date.UTC(2026, 11, 22, 16, 5, 25));
        compare(Deck.parseTime("nonsense"), 0);
    }
}
