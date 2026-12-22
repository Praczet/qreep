import QtQuick
import QtQuick.Shapes

// A heartbeat line. All well: a slow, low swell. One beat per warning; urgent beats
// are taller and sharper. A dot travels along it, so the page feels awake without
// moving anything you need to read.
Item {
    id: rootDoctorPulse

    required property QtObject dt
    // How many warnings and urgent problems: the beats.
    property int warnings: 0
    property int urgent: 0
    property bool running: true
    property real phase: 0
    // 0..1: how much of the line is drawn. The page's entrance drives it.
    property real reveal: 1

    readonly property int beats: Math.min(6, warnings + urgent)
    readonly property color tone: urgent > 0 ? dt.urgentColor : warnings > 0 ? dt.warningColor : dt.goodColor

    implicitWidth: dt.pulseWidth
    implicitHeight: dt.pulseHeight

    // Height of the line at x, from -1 (down) to 1 (up), before scaling.
    function level(x) {
        const share = x / Math.max(1, width);

        if (beats === 0)
            return 0.12 * Math.sin(share * 2 * Math.PI * 2);

        let value = 0.04 * Math.sin(share * 2 * Math.PI * 3);
        for (let beat = 0; beat < beats; beat++) {
            const centre = (beat + 1) / (beats + 1);
            const tall = beat < urgent ? 1 : 0.62;
            const d = (share - centre) * 60;

            // A small bump, the spike, the dip after it.
            value += 0.16 * Math.exp(-Math.pow(d + 2.6, 2) * 1.5);
            value += tall * Math.exp(-Math.pow(d, 2) * 6);
            value -= tall * 0.42 * Math.exp(-Math.pow(d - 0.55, 2) * 8);
            value += 0.1 * Math.exp(-Math.pow(d - 3, 2) * 1.2);
        }
        return value;
    }

    function pointAt(x) {
        return Qt.point(x, height / 2 - level(x) * (height / 2 - 8));
    }

    NumberAnimation on phase {
        from: 0
        to: 1
        duration: rootDoctorPulse.dt.pulseDuration
        loops: Animation.Infinite
        running: rootDoctorPulse.running
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: Qt.alpha(rootDoctorPulse.tone, 0.75)
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathPolyline {
                path: {
                    const points = [];
                    const steps = 420;

                    for (let step = 0; step <= Math.round(steps * rootDoctorPulse.reveal); step++)
                        points.push(rootDoctorPulse.pointAt(step / steps * rootDoctorPulse.width));
                    return rootDoctorPulse.width > 0 && points.length > 1 ? points : [];
                }
            }
        }
    }

    Item {
        readonly property point at: rootDoctorPulse.pointAt(rootDoctorPulse.phase * rootDoctorPulse.width)

        x: at.x
        y: at.y
        // Fades in and out at the ends, so the loop has no seam; waits for the line.
        opacity: rootDoctorPulse.reveal < 1 ? 0 : Math.min(1, Math.min(rootDoctorPulse.phase, 1 - rootDoctorPulse.phase) * 12)

        Rectangle {
            anchors.centerIn: parent
            width: 26
            height: width
            radius: width / 2
            color: Qt.alpha(rootDoctorPulse.tone, 0.22)
        }

        Rectangle {
            anchors.centerIn: parent
            width: 10
            height: width
            radius: width / 2
            color: rootDoctorPulse.tone
        }
    }
}
