import QtQuick
import QtQuick.Shapes
import "../../components"

// One thing on the map, with the branch it hangs on.
Item {
    id: rootByMyMindNode

    required property QtObject st
    required property QtObject geometry
    required property var node
    required property var kin
    // The node it grows from; null for the title.
    property Item stem: null
    property color hue: st.accentColor
    property point spot: Qt.point(0, 0)
    property bool shown: false
    property bool opened: false
    property bool current: false
    // 1 on the thread you follow, less beside it.
    property real nearness: 1
    // Off until the map has its first shape, so it does not fly in from the middle.
    property bool lively: false
    property real presence: 1
    property int order: 0
    // While a new map draws itself: first the branch grows, then the words come.
    property real arrived: 1
    // Its bead: the number, whether you want to see it, and when it is its turn.
    property string number: ""
    // A dotted line starts or ends here; the mark has the colour of its other end.
    property bool tied: false
    property color tieHue: hue
    property bool numbered: false
    // You are typing a number: every node shows its own, and the ones it cannot be are quieter.
    property bool counted: false
    property bool possible: true
    property int turn: 0
    // Its place among the brothers on its side, counted from the middle one.
    property real lane: 0
    property int crowd: 1
    // [colour of the first branch, of the last], per side; empty without at least two.
    property var rightRim: []
    property var leftRim: []
    readonly property int rank: Math.min(kin.depth, 1)
    readonly property real rimMargin: st.rimMargin[rank]
    readonly property real rimCorner: Math.min(st.rimRadius[rank], height / 2 + rimMargin)

    readonly property bool heading: node.kind === "heading"
    readonly property bool code: node.kind === "code"
    readonly property bool star: node.hints.includes("star")
    readonly property bool parted: kin.children.length > 0
    readonly property bool leftward: kin.side < 0
    // A long text is whole while you are at it.
    readonly property string words: node.brief && !current ? node.brief : node.text
    readonly property string remark: node.noteBrief && !current ? node.noteBrief : node.note || ""
    // What its branch says. The branch is that much longer, and the words lie on its flat end.
    readonly property string say: node.sayBrief && !current ? node.sayBrief : node.say || ""
    readonly property real sayWidth: saying.item ? saying.item.width + sayAside + 14 : 0
    readonly property real sayHeight: saying.item ? saying.item.height + 6 : 0
    readonly property real numberWidth: counted && !bead.big ? bead.width + 24 : 0
    // Only a topic has a bead to keep clear of.
    readonly property int sayAside: kin.depth === 1 ? 34 : 12
    required property QtObject search
    // The words searched for, when this node has them.
    property string query: ""
    // A search has hits folded away in here.
    property bool calling: false

    // Its small round picture, or the icon of its diagram, or null.
    readonly property Item round: (node.pictures || node.diagram) && body.item ? body.item.round : null

    readonly property real said: Math.max(0, Math.min(1, arrived * 1.8 - 0.8))

    property bool met: false

    signal picked
    signal linked(string target)
    signal pictured

    onShownChanged: met = met || shown
    Component.onCompleted: met = met || shown

    x: spot.x
    y: spot.y
    width: body.item ? body.item.width : 0
    height: body.item ? body.item.height : 0
    opacity: (shown ? 1 : 0) * presence
    visible: opacity > 0.01
    z: current ? 1 : 0

    // Brothers arrive one after another, like drops along a twig.
    readonly property int pace: st.growDuration + Math.min(order, 8) * 45

    Behavior on x {
        enabled: rootByMyMindNode.lively && (rootByMyMindNode.shown || rootByMyMindNode.visible)
        NumberAnimation { duration: rootByMyMindNode.pace; easing.type: Easing.OutBack; easing.overshoot: 0.7 }
    }
    Behavior on y {
        enabled: rootByMyMindNode.lively && (rootByMyMindNode.shown || rootByMyMindNode.visible)
        NumberAnimation { duration: rootByMyMindNode.pace; easing.type: Easing.OutBack; easing.overshoot: 0.7 }
    }
    Behavior on opacity {
        enabled: rootByMyMindNode.lively
        NumberAnimation { duration: rootByMyMindNode.shown ? rootByMyMindNode.pace * 0.8 : 220 }
    }

    Loader {
        active: rootByMyMindNode.stem !== null && (rootByMyMindNode.shown || rootByMyMindNode.visible)
        z: -1

        sourceComponent: Shape {
            id: branch

            readonly property Item stem: rootByMyMindNode.stem
            readonly property int way: rootByMyMindNode.leftward ? -1 : 1
            readonly property real fromX: stem.x - rootByMyMindNode.x + (way > 0 ? stem.width + stem.rimMargin - 0.5 : 0.5 - stem.rimMargin)
            // They leave side by side, not all from one point.
            readonly property real fromY: stem.y + stem.height / 2 - rootByMyMindNode.y + rootByMyMindNode.lane * laneStep
            readonly property real laneStep: stem.laneStep(rootByMyMindNode.crowd)
            // Many of them reach into the corners, where the frame curves away from them.
            readonly property real topX: onFrame(fromY - base)
            readonly property real bottomX: onFrame(fromY + base)
            // To the words, or only just under the bead: it is a little see-through.
            readonly property real reach: way > 0 ? -fromX : fromX - rootByMyMindNode.width
            readonly property real short: 8 + Math.max(0, Math.min(bead.away + bead.width / 2 - 2, reach - 16) - 8) * Math.min(1, bead.threaded)
            readonly property real toX: way > 0 ? -short : rootByMyMindNode.width + short
            readonly property real toY: rootByMyMindNode.height / 2
            // Where the curve ends, and the flat part for the words begins.
            readonly property real kneeX: toX - way * rootByMyMindNode.sayWidth
            readonly property real bend: (kneeX - fromX) * 0.52
            readonly property int depth: Math.min(rootByMyMindNode.kin.depth, 3)
            readonly property real base: Math.min(rootByMyMindNode.st.branchBase[depth], Math.max(1.2, laneStep)) / 2
            readonly property real tip: rootByMyMindNode.st.branchTip[depth] / 2 * (rootByMyMindNode.star ? 1.8 : 1)

            function onFrame(y) {
                const top = stem.y - stem.rimMargin - rootByMyMindNode.y;

                return fromX - way * rootByMyMindNode.geometry.curvedIn(y - top, stem.height + stem.rimMargin * 2, stem.rimCorner);
            }

            // It grows out of the frame.
            transform: Scale {
                readonly property real grown: 1 - Math.pow(1 - Math.min(1, rootByMyMindNode.arrived * 1.3), 3)

                origin.x: branch.fromX
                origin.y: branch.fromY
                xScale: grown
                yScale: grown
            }
            preferredRendererType: Shape.CurveRenderer
            opacity: 0.3 + 0.45 * rootByMyMindNode.nearness

            ShapePath {
                strokeWidth: -1
                fillColor: rootByMyMindNode.hue
                startX: branch.topX
                startY: branch.fromY - branch.base

                PathCubic {
                    x: branch.kneeX
                    y: branch.toY - branch.tip
                    control1X: branch.fromX + branch.bend
                    control1Y: branch.fromY - branch.base * 0.7
                    control2X: branch.kneeX - branch.bend
                    control2Y: branch.toY - branch.tip
                }
                PathLine {
                    x: branch.toX
                    y: branch.toY - branch.tip
                }
                PathLine {
                    x: branch.toX
                    y: branch.toY + branch.tip
                }
                PathLine {
                    x: branch.kneeX
                    y: branch.toY + branch.tip
                }
                PathCubic {
                    x: branch.bottomX
                    y: branch.fromY + branch.base
                    control1X: branch.kneeX - branch.bend
                    control1Y: branch.toY + branch.tip
                    control2X: branch.fromX + branch.bend
                    control2Y: branch.fromY + branch.base * 0.7
                }
            }
        }
    }

    Repeater {
        model: [rootByMyMindNode.rightRim, rootByMyMindNode.leftRim]

        ByMyMindRim {
            required property var modelData
            required property int index

            x: -rootByMyMindNode.rimMargin
            y: -rootByMyMindNode.rimMargin
            width: rootByMyMindNode.width + rootByMyMindNode.rimMargin * 2
            height: rootByMyMindNode.height + rootByMyMindNode.rimMargin * 2
            way: index === 0 ? 1 : -1
            first: modelData.length > 0 ? modelData[0] : rootByMyMindNode.hue
            last: modelData.length > 0 ? modelData[1] : first
            radius: rootByMyMindNode.st.rimRadius[rootByMyMindNode.rank]
            thickness: rootByMyMindNode.st.rimThickness[rootByMyMindNode.rank]
            arm: Math.min(rootByMyMindNode.st.rimArm[rootByMyMindNode.rank], rootByMyMindNode.width * 0.3)
            shown: modelData.length > 0 && rootByMyMindNode.opened
            opacity: 0.3 + 0.45 * rootByMyMindNode.nearness
        }
    }

    // A long file has hundreds of nodes; the ones you never unfold are never made.
    Loader {
        id: body

        active: rootByMyMindNode.met
        opacity: (0.4 + 0.6 * rootByMyMindNode.nearness) * rootByMyMindNode.said

        Behavior on opacity {
            enabled: rootByMyMindNode.arrived === 1
            NumberAnimation { duration: 320 }
        }

        sourceComponent: Item {
            readonly property Item round: picture.round
            // A book has its cover beside the title. Any other title wears its picture on top, and
            // everywhere else it stands where the branch arrives.
            readonly property bool bound: rootByMyMindNode.node.book === true && picture.visible
            readonly property bool crowned: picture.visible && rootByMyMindNode.kin.depth === 0 && !bound
            readonly property real aside: picture.visible && !crowned ? picture.width + (bound ? 22 : 10) : 0
            readonly property real wordsHeight: label.height + (note.visible ? note.height + 8 : 0) + padY * 2
            readonly property real textX: rootByMyMindNode.leftward ? 0 : aside
            readonly property real textY: crowned ? picture.height + 10 : Math.max(0, (picture.visible ? picture.height : 0) - wordsHeight) / 2

            width: aside + (mark.visible ? mark.width + 8 : 0) + Math.max(label.width, note.visible ? note.width : 0) + padX * 2
            height: Math.max(crowned ? 0 : picture.visible ? picture.height : 0, textY + wordsHeight)

            readonly property int padX: rootByMyMindNode.code ? rootByMyMindNode.st.panePaddingX : 0
            readonly property int padY: rootByMyMindNode.code ? rootByMyMindNode.st.panePaddingY : 0

            Rectangle {
                id: pane

                visible: rootByMyMindNode.code
                x: parent.textX
                y: parent.textY
                width: parent.width - parent.aside
                height: parent.wordsHeight
                radius: rootByMyMindNode.st.paneRadius
                border.width: 1
                border.color: rootByMyMindNode.st.paneRimColor
                gradient: Gradient {
                    GradientStop { position: 0; color: rootByMyMindNode.st.paneTopColor }
                    GradientStop { position: 1; color: rootByMyMindNode.st.paneBottomColor }
                }
            }

            Rectangle {
                // The pane is its own frame.
                anchors.fill: rootByMyMindNode.code ? pane : parent
                anchors.margins: rootByMyMindNode.code ? 0 : -9
                radius: 14
                color: rootByMyMindNode.hue
                opacity: rootByMyMindNode.kin.depth === 0 ? 0 : rootByMyMindNode.current ? (rootByMyMindNode.code ? 0.07 : 0.15) : mouse.containsMouse ? 0.07 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 200 }
                }
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                anchors.margins: -9
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: event => {
                    const at = mapToItem(label, event.x, event.y);
                    const target = label.linkAt(at.x, at.y);

                    if (target.length > 0)
                        rootByMyMindNode.linked(target);
                    else
                        rootByMyMindNode.picked();
                }
            }

            QyPicture {
                id: picture

                x: parent.crowned ? (parent.width - width) / 2 : rootByMyMindNode.leftward ? parent.width - width : 0
                y: parent.crowned ? 0 : (parent.height - height) / 2
                pictures: rootByMyMindNode.node.pictures || []
                glyph: rootByMyMindNode.node.diagram ? "󱁉" : ""
                size: parent.bound ? rootByMyMindNode.st.coverSize : rootByMyMindNode.st.pictureSize
                tone: rootByMyMindNode.hue
                iconFontFamily: rootByMyMindNode.st.codeFamily
                chosen: rootByMyMindNode.current
                onClicked: rootByMyMindNode.pictured()
            }

            // A number, or the ring of a task: empty, half, full.
            Item {
                id: mark

                visible: rootByMyMindNode.node.mark !== undefined || rootByMyMindNode.node.state !== undefined
                width: rootByMyMindNode.node.state !== undefined ? 11 : number.implicitWidth
                height: 20
                x: parent.textX
                y: parent.textY

                Text {
                    id: number

                    visible: rootByMyMindNode.node.state === undefined
                    text: rootByMyMindNode.node.mark || ""
                    color: rootByMyMindNode.hue
                    font.pixelSize: rootByMyMindNode.st.textPixelSize
                }

                Rectangle {
                    visible: rootByMyMindNode.node.state !== undefined
                    y: 5
                    width: 11
                    height: 11
                    radius: 6
                    color: rootByMyMindNode.node.state === "done" ? rootByMyMindNode.hue : "transparent"
                    border.width: 1.5
                    border.color: rootByMyMindNode.hue

                    Rectangle {
                        visible: rootByMyMindNode.node.state === "doing"
                        anchors.centerIn: parent
                        width: 5
                        height: 5
                        radius: 3
                        color: rootByMyMindNode.hue
                    }
                }
            }

            Text {
                id: label

                readonly property int depth: rootByMyMindNode.kin.depth
                readonly property int most: rootByMyMindNode.node.kind === "code" ? 100000 : rootByMyMindNode.heading ? rootByMyMindNode.st.headingWidth : rootByMyMindNode.st.textWidth

                x: parent.bound ? parent.aside : depth === 0 ? (parent.width - width) / 2 : parent.textX + (mark.visible ? mark.width + 8 : parent.padX)
                y: parent.textY + parent.padY
                text: rootByMyMindNode.styled(rootByMyMindNode.search.mark(rootByMyMindNode.words, rootByMyMindNode.query))
                onTextChanged: balance()
                Component.onCompleted: balance()
                textFormat: Text.RichText
                wrapMode: Text.Wrap
                lineHeight: rootByMyMindNode.heading ? 1.1 : 1.25
                horizontalAlignment: depth === 0 && !parent.bound ? Text.AlignHCenter : Text.AlignLeft
                color: rootByMyMindNode.node.state === "done" ? rootByMyMindNode.st.dimColor : depth === 1 && rootByMyMindNode.heading || rootByMyMindNode.star ? Qt.lighter(rootByMyMindNode.hue, 1.12) : rootByMyMindNode.st.textColor
                font.family: rootByMyMindNode.node.kind === "code" ? rootByMyMindNode.st.codeFamily : Qt.application.font.family
                font.pixelSize: rootByMyMindNode.node.kind === "code" ? rootByMyMindNode.st.codePixelSize : (rootByMyMindNode.heading || depth === 0 ? rootByMyMindNode.st.headingPixelSizes[Math.min(depth, 2)] : rootByMyMindNode.st.textPixelSize) + (rootByMyMindNode.star ? 3 : 0)
                // No ligatures: "<!--" must look like what you have to type.
                font.features: ({ calt: 0, liga: 0 })
                font.weight: depth === 0 ? Font.Light : rootByMyMindNode.heading ? Font.Medium : Font.Normal

                // The narrowest box with the same number of lines: no lonely last word, and
                // the branch touches the text on the left side too.
                function balance() {
                    const full = Math.ceil(implicitWidth);

                    width = Math.min(full, most);
                    if (full <= most)
                        return;
                    const tall = contentHeight;
                    let narrow = most * 0.5;
                    let wide = most;
                    while (wide - narrow > 6) {
                        width = Math.round((narrow + wide) / 2);
                        if (contentHeight > tall)
                            narrow = width;
                        else
                            wide = width;
                    }
                    width = wide;
                }
            }

            Text {
                id: note

                readonly property bool ofBook: rootByMyMindNode.node.book === true

                visible: rootByMyMindNode.remark.length > 0
                x: parent.bound ? parent.aside : (parent.width - width) / 2
                y: label.y + label.height + 8
                width: !visible ? 0 : ofBook ? undefined : rootByMyMindNode.st.headingWidth
                text: visible ? rootByMyMindNode.styled(rootByMyMindNode.search.mark(rootByMyMindNode.remark, rootByMyMindNode.query)) : ""
                textFormat: Text.RichText
                // A book's lines are short, and cut where they should be.
                wrapMode: ofBook ? Text.NoWrap : Text.Wrap
                lineHeight: ofBook ? 1.2 : 1
                horizontalAlignment: parent.bound ? Text.AlignLeft : Text.AlignHCenter
                color: rootByMyMindNode.st.dimColor
                font.pixelSize: rootByMyMindNode.st.textPixelSize
            }
        }
    }

    // What the branch says, level above its flat end.
    Loader {
        id: saying

        active: rootByMyMindNode.met && rootByMyMindNode.say.length > 0
        x: rootByMyMindNode.leftward ? rootByMyMindNode.width + rootByMyMindNode.sayAside : -rootByMyMindNode.sayAside - width
        // Clear of a number on the same branch.
        y: rootByMyMindNode.height / 2 - height - 5 - (rootByMyMindNode.kin.depth > 1 ? 6 * Math.min(1, bead.threaded) : 0)
        opacity: (0.35 + 0.55 * rootByMyMindNode.nearness) * rootByMyMindNode.said

        sourceComponent: Item {
            width: Math.ceil(Math.min(words.implicitWidth, words.contentWidth))
            height: words.height

            Text {
                id: words

                x: (parent.width - width) / 2
                width: Math.min(measure.implicitWidth + 1, rootByMyMindNode.st.sayWidth)
                text: rootByMyMindNode.styled(rootByMyMindNode.search.mark(rootByMyMindNode.say, rootByMyMindNode.query))
                textFormat: Text.RichText
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                color: Qt.lighter(rootByMyMindNode.hue, 1.12)
                font.pixelSize: rootByMyMindNode.st.sayPixelSize
                font.italic: true
            }

            // How long the words are in one line.
            Text {
                id: measure

                visible: false
                text: words.text
                textFormat: Text.RichText
                font: words.font
            }
        }
    }

    // A bead on the branch, with its place in the file. Below the topics it is smaller, and longer.
    Rectangle {
        id: bead

        readonly property bool wanted: (rootByMyMindNode.numbered || rootByMyMindNode.counted) && rootByMyMindNode.number.length > 0
        readonly property bool big: rootByMyMindNode.kin.depth < 2
        property real threaded: wanted ? 1 : 0
        // From the words to its middle.
        readonly property real away: 9 + width / 2

        width: big ? height : Math.max(height, Math.ceil(digits.implicitWidth) + 10)
        height: big ? rootByMyMindNode.st.beadSize : rootByMyMindNode.st.smallBeadSize
        radius: height / 2
        x: (rootByMyMindNode.leftward ? rootByMyMindNode.width + away : -away) - width / 2
        y: rootByMyMindNode.height / 2 - height / 2
        visible: threaded > 0.01
        scale: threaded
        opacity: (rootByMyMindNode.counted ? (rootByMyMindNode.possible ? 1 : 0.42) : 0.55 + 0.45 * rootByMyMindNode.nearness) * rootByMyMindNode.said
        color: rootByMyMindNode.hue

        // One after another, the way you read them. They leave together.
        Behavior on threaded {
            SequentialAnimation {
                PauseAnimation { duration: bead.wanted && !rootByMyMindNode.counted ? rootByMyMindNode.turn * 55 : 0 }
                NumberAnimation { duration: bead.wanted && !rootByMyMindNode.counted ? 380 : 180; easing.type: bead.wanted ? Easing.OutBack : Easing.InCubic; easing.overshoot: 2 }
            }
        }

        Text {
            id: digits

            anchors.centerIn: parent
            text: rootByMyMindNode.number
            color: rootByMyMindNode.st.markTextColor
            font.pixelSize: !bead.big ? 11 : rootByMyMindNode.number.length > 2 ? 9 : 12
            font.weight: Font.DemiBold
        }
    }

    Row {
        visible: rootByMyMindNode.tied
        x: rootByMyMindNode.kin.depth === 0 ? (rootByMyMindNode.width - width) / 2 : rootByMyMindNode.leftward ? rootByMyMindNode.width - width : 0
        y: rootByMyMindNode.height + 2
        spacing: 4
        opacity: (0.4 + 0.5 * rootByMyMindNode.nearness) * rootByMyMindNode.said

        Repeater {
            model: 5

            Rectangle {
                width: 3
                height: 3
                radius: 1.5
                color: rootByMyMindNode.tieHue
            }
        }
    }

    // Something is folded in here. The more there is, the bigger the bud.
    Rectangle {
        readonly property real full: rootByMyMindNode.st.budSize + Math.min(7, Math.sqrt(rootByMyMindNode.node.count))

        visible: rootByMyMindNode.parted && rootByMyMindNode.kin.depth > 0 && scale > 0.01
        x: (rootByMyMindNode.leftward ? -14 : rootByMyMindNode.width + 14) - width / 2
        y: rootByMyMindNode.height / 2 - height / 2
        width: full
        height: full
        radius: full / 2
        color: rootByMyMindNode.calling ? Qt.lighter(rootByMyMindNode.hue, 1.15) : rootByMyMindNode.hue
        opacity: (rootByMyMindNode.calling ? 1 : 0.35 + 0.5 * rootByMyMindNode.nearness) * rootByMyMindNode.said
        scale: rootByMyMindNode.opened ? 0 : rootByMyMindNode.calling ? 1.5 : 1

        Behavior on scale {
            NumberAnimation { duration: 260; easing.type: Easing.OutBack }
        }
    }

    // Room for each of `count` branches on the side of the frame, half of its corners included.
    function laneStep(count) {
        const room = height + rimMargin * 2 - rimCorner;

        return Math.min(st.laneMost[rank], room / Math.max(1, count));
    }

    function styled(words) {
        const hex = colour => "#" + [colour.r, colour.g, colour.b].map(part => Math.round(part * 255).toString(16).padStart(2, "0")).join("");
        const soft = hex(Qt.tint(st.textColor, Qt.alpha(hue, 0.6)));

        const token = { k: hex(Qt.lighter(hue, 1.12)), q: hex(st.besideColor(hue)), n: hex(st.besideColor(hue)), r: hex(st.commentColor) };

        // The tool escapes everything the file says, so these tags are only its own.
        return words.replace(/<([kqnr])>/g, (tag, name) => "<span style=\"color:" + token[name] + (name === "r" ? ";font-style:italic" : "") + "\">").replace(/<\/[kqnrm]>/g, "</span>").replace(/<m>/g, "<span style=\"color:" + hex(st.markTextColor) + ";background-color:" + hex(current ? Qt.lighter(hue, 1.12) : hue) + "\">").replace(/<code>/g, "<span style=\"font-family:'" + st.codeFamily + "';font-size:" + (st.textPixelSize - 2) + "px;color:" + soft + "\">").replace(/<\/code>/g, "</span>").replace(/<a /g, "<a style=\"text-decoration:none;color:" + hex(Qt.lighter(hue, 1.15)) + "\" ");
    }
}
