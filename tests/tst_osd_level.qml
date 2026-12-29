import QtQuick
import QtTest
import "../modules/osd"

TestCase {
    name: "OsdLevel"

    QtObject {
        id: look

        readonly property string iconFontFamily: "monospace"
        readonly property QtObject modules: QtObject {
            readonly property OsdTheme osd: OsdTheme {
                qreep: QtObject {
                    readonly property color surface: "#222222"
                    readonly property color outline: "#555555"
                    readonly property color on_surface: "#eeeeee"
                    readonly property color on_surface_variant: "#bbbbbb"
                    readonly property color primary: "#99ccaa"
                    readonly property color on_primary: "#113322"
                }
            }
        }
    }

    OsdLevelCard {
        id: card

        theme: look
        level: ({})
    }

    function sign(level) {
        card.level = level;
        return card.sign;
    }

    function test_bar_stops_at_full() {
        card.level = { kind: "volume", value: 130 };
        compare(card.filled, 1);
        card.level = { kind: "volume", value: 0 };
        compare(card.filled, 0);
        tryCompare(findChild(card, "fill"), "width", 0);
    }

    function test_sign_follows_the_level() {
        const steps = [10, 50, 90].map(value => sign({ kind: "volume", value: value }));

        verify(steps[0] !== steps[1] && steps[1] !== steps[2]);
        compare(sign({ kind: "volume", value: 90, muted: true }), sign({ kind: "volume", value: 0 }));
        verify(sign({ kind: "mic", value: 90 }) !== sign({ kind: "mic", value: 90, muted: true }));
    }
}
