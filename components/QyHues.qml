import QtQuick

// The colours of bymymind and bymysoul: related, soft, and never a rainbow.
//
// No Quickshell in here, so qmltestrunner can load it.
QtObject {
    id: rootQyHues

    // The theme's accent, where the wheel starts.
    property color accentColor: "white"
    // What a file may name. The tools know the same names: tools/common/colours.py.
    readonly property var named: ({ red: 0, orange: 0.07, yellow: 0.14, green: 0.33, teal: 0.48, blue: 0.6, purple: 0.74, pink: 0.9 })

    // `along` from 0 to 1 is `reach` of the wheel, starting at the accent.
    function along(along, reach) {
        const start = accentColor.hsvHue < 0 ? 0.55 : accentColor.hsvHue;

        return softly((start + along * reach) % 1);
    }

    function byName(name) {
        return softly(named[name]);
    }

    function softly(hue) {
        return Qt.hsva(hue, 0.3, 0.88, 1);
    }
}
