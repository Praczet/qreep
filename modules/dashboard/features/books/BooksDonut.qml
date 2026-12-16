import QtQuick

// A ring split by medium (audio, ebook, book, other) with a number in the middle.
// An empty ring is drawn as a faint track, so quiet months still have a place.
Canvas {
    id: rootBooksDonut

    required property QtObject theme
    // { audio: n, ebook: n, book: n, other: n }
    property var counts: ({})
    property var colors: ({})
    property real size: 40
    property real ringWidth: Math.max(3, size * 0.12)
    property string label: ""
    property real labelPixelSize: size * 0.32
    property bool dim: false

    readonly property var order: ["audio", "ebook", "book", "other"]
    readonly property int total: order.reduce((sum, key) => sum + Number(counts[key] || 0), 0)
    readonly property color trackColor: Qt.rgba(theme.modules.dashboard.borderColor.r, theme.modules.dashboard.borderColor.g, theme.modules.dashboard.borderColor.b, 0.35)

    width: size
    height: size
    opacity: dim ? 0.45 : 1

    onCountsChanged: requestPaint()
    onColorsChanged: requestPaint()
    onSizeChanged: requestPaint()

    onPaint: {
        const context = getContext("2d");
        const center = width / 2;
        const radius = center - ringWidth / 2 - 1;
        const gap = total > 1 ? 0.06 : 0;
        let start = -Math.PI / 2;

        context.reset();
        context.lineWidth = ringWidth;
        context.strokeStyle = trackColor;
        context.beginPath();
        context.arc(center, center, radius, 0, Math.PI * 2);
        context.stroke();

        if (total === 0)
            return;

        for (let index = 0; index < order.length; index++) {
            const count = Number(counts[order[index]] || 0);

            if (count === 0)
                continue;

            const sweep = count / total * Math.PI * 2;

            context.strokeStyle = colors[order[index]] || trackColor;
            context.beginPath();
            context.arc(center, center, radius, start + gap / 2, start + Math.max(gap / 2 + 0.01, sweep - gap / 2));
            context.stroke();
            start += sweep;
        }
    }

    Text {
        anchors.centerIn: parent
        text: rootBooksDonut.label
        color: rootBooksDonut.theme.modules.dashboard.primaryTextColor
        font.pixelSize: rootBooksDonut.labelPixelSize
        font.bold: true
    }
}
