import QtQuick
import QtQuick.Shapes

// A package and its direct neighbours: what needs it on the left, what it needs on the
// right, each joined to it by a curve. One level only, because that is what
// `triagectl why` reads (pactree -d 1). Click a name to go there.
Item {
    id: rootTriageNeighbourhood

    required property QtObject tt
    property string packageName: ""
    property var requiredBy: []
    property var requires: []
    // Explicit packages need no reason to stay; a dependency nothing needs is an orphan.
    property bool explicitlyInstalled: false
    // 0..1: the curves grow out of the middle, then the names arrive.
    property real reveal: 1
    // "", "left" or "right": which side is opened out to its whole list.
    property string expanded: ""

    signal picked(string packageName)

    onPackageNameChanged: expanded = ""

    readonly property var shownLeft: requiredBy.slice(0, tt.neighbourhoodShown)
    readonly property var shownRight: requires.slice(0, tt.neighbourhoodShown)
    readonly property real sideWidth: (width - centre.width) / 2 - 40

    // The package itself.
    Rectangle {
        id: centre

        visible: rootTriageNeighbourhood.expanded.length === 0
        anchors.centerIn: parent
        width: Math.min(centreName.implicitWidth + 40, rootTriageNeighbourhood.width * 0.34)
        height: 44
        radius: 22
        color: Qt.alpha(rootTriageNeighbourhood.tt.accentColor, 0.16)
        border.width: 1.5
        border.color: rootTriageNeighbourhood.tt.accentColor
        scale: 0.8 + 0.2 * Math.min(1, rootTriageNeighbourhood.reveal * 2)

        Text {
            id: centreName

            anchors.centerIn: parent
            width: parent.width - 24
            horizontalAlignment: Text.AlignHCenter
            text: rootTriageNeighbourhood.packageName
            textFormat: Text.PlainText
            color: rootTriageNeighbourhood.tt.textColor
            font.pixelSize: rootTriageNeighbourhood.tt.bodyPixelSize
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
    }

    Text {
        visible: rootTriageNeighbourhood.expanded.length === 0
        anchors.horizontalCenter: centre.horizontalCenter
        anchors.top: centre.bottom
        anchors.topMargin: 10
        text: rootTriageNeighbourhood.requiredBy.length === 0 && !rootTriageNeighbourhood.explicitlyInstalled ? "nothing needs it" : ""
        color: rootTriageNeighbourhood.tt.warningColor
        font.pixelSize: rootTriageNeighbourhood.tt.smallPixelSize
    }

    Repeater {
        model: [
            { "side": -1, "names": rootTriageNeighbourhood.shownLeft, "all": rootTriageNeighbourhood.requiredBy, "title": "needed by" },
            { "side": 1, "names": rootTriageNeighbourhood.shownRight, "all": rootTriageNeighbourhood.requires, "title": "needs" }
        ]

        Item {
            id: wing

            required property var modelData

            readonly property int side: modelData.side
            readonly property int count: modelData.names.length + (modelData.all.length > modelData.names.length ? 1 : 0)
            // Where this wing's names sit, and where their curves meet the middle.
            readonly property real nameX: side < 0 ? 0 : rootTriageNeighbourhood.width - rootTriageNeighbourhood.sideWidth
            readonly property real joinX: side < 0 ? centre.x : centre.x + centre.width
            readonly property real tipX: side < 0 ? rootTriageNeighbourhood.sideWidth + 8 : rootTriageNeighbourhood.width - rootTriageNeighbourhood.sideWidth - 8
            readonly property real step: count > 1 ? Math.min(32, (rootTriageNeighbourhood.height - 30) / (count - 1)) : 0

            anchors.fill: parent
            visible: rootTriageNeighbourhood.expanded.length === 0

            function rowY(index) {
                return rootTriageNeighbourhood.height / 2 + (index - (count - 1) / 2) * step;
            }

            Text {
                x: wing.side < 0 ? wing.nameX : wing.nameX + rootTriageNeighbourhood.sideWidth - width
                y: wing.count > 0 ? wing.rowY(0) - 34 : rootTriageNeighbourhood.height / 2 - 30
                text: wing.modelData.title.toUpperCase() + "  " + wing.modelData.all.length
                color: rootTriageNeighbourhood.tt.faintColor
                font.pixelSize: rootTriageNeighbourhood.tt.headingPixelSize - 2
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            Text {
                visible: wing.modelData.all.length === 0
                x: wing.side < 0 ? wing.nameX : wing.nameX + rootTriageNeighbourhood.sideWidth - width
                y: rootTriageNeighbourhood.height / 2 - height / 2
                text: "nothing"
                color: rootTriageNeighbourhood.tt.faintColor
                font.pixelSize: rootTriageNeighbourhood.tt.smallPixelSize
            }

            Repeater {
                model: wing.count

                Item {
                    id: link

                    required property int index

                    readonly property bool more: index >= wing.modelData.names.length
                    readonly property string name: more ? "and " + (wing.modelData.all.length - wing.modelData.names.length) + " more" : wing.modelData.names[index]
                    readonly property real y0: wing.rowY(index)
                    // Later names arrive later.
                    readonly property real arrived: Math.max(0, Math.min(1, rootTriageNeighbourhood.reveal * 1.6 - 0.3 - index * 0.06))

                    anchors.fill: parent

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        opacity: link.arrived

                        ShapePath {
                            strokeColor: rootTriageNeighbourhood.tt.lineColor
                            strokeWidth: 1.5
                            fillColor: "transparent"
                            startX: wing.joinX
                            startY: rootTriageNeighbourhood.height / 2

                            PathCubic {
                                x: wing.joinX + (wing.tipX - wing.joinX) * link.arrived
                                y: rootTriageNeighbourhood.height / 2 + (link.y0 - rootTriageNeighbourhood.height / 2) * link.arrived
                                control1X: wing.joinX + (wing.tipX - wing.joinX) * 0.5 * link.arrived
                                control1Y: rootTriageNeighbourhood.height / 2
                                control2X: wing.joinX + (wing.tipX - wing.joinX) * 0.5 * link.arrived
                                control2Y: rootTriageNeighbourhood.height / 2 + (link.y0 - rootTriageNeighbourhood.height / 2) * link.arrived
                            }
                        }
                    }

                    Text {
                        x: wing.side < 0 ? wing.nameX + rootTriageNeighbourhood.sideWidth - width : wing.nameX
                        y: link.y0 - height / 2
                        width: Math.min(implicitWidth, rootTriageNeighbourhood.sideWidth)
                        horizontalAlignment: wing.side < 0 ? Text.AlignRight : Text.AlignLeft
                        opacity: link.arrived
                        text: link.name
                        textFormat: Text.PlainText
                        color: nameMouse.containsMouse ? rootTriageNeighbourhood.tt.accentColor : link.more ? rootTriageNeighbourhood.tt.faintColor : rootTriageNeighbourhood.tt.dimColor
                        font.pixelSize: rootTriageNeighbourhood.tt.smallPixelSize
                        font.underline: nameMouse.containsMouse
                        elide: Text.ElideRight

                        MouseArea {
                            id: nameMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (link.more)
                                    rootTriageNeighbourhood.expanded = wing.side < 0 ? "left" : "right";
                                else
                                    rootTriageNeighbourhood.picked(link.name);
                            }
                        }
                    }
                }
            }
        }
    }

    // One side opened out: every name, in columns, each one a way there.
    Item {
        id: whole

        readonly property var names: rootTriageNeighbourhood.expanded === "left" ? rootTriageNeighbourhood.requiredBy : rootTriageNeighbourhood.requires

        visible: rootTriageNeighbourhood.expanded.length > 0
        anchors.fill: parent

        Text {
            id: wholeTitle

            text: (rootTriageNeighbourhood.expanded === "left" ? "NEEDED BY  " : "NEEDS  ") + whole.names.length
            color: rootTriageNeighbourhood.tt.faintColor
            font.pixelSize: rootTriageNeighbourhood.tt.headingPixelSize - 2
            font.weight: Font.DemiBold
            font.letterSpacing: 1.2
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: wholeTitle.verticalCenter
            text: "‹ back to " + rootTriageNeighbourhood.packageName
            textFormat: Text.PlainText
            color: backMouse.containsMouse ? rootTriageNeighbourhood.tt.accentColor : rootTriageNeighbourhood.tt.dimColor
            font.pixelSize: rootTriageNeighbourhood.tt.smallPixelSize

            MouseArea {
                id: backMouse

                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rootTriageNeighbourhood.expanded = ""
            }
        }

        GridView {
            id: wholeGrid

            anchors.fill: parent
            anchors.topMargin: wholeTitle.height + 14
            model: whole.visible ? whole.names : []
            cellWidth: width / Math.max(1, Math.floor(width / 180))
            cellHeight: 26
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            delegate: Text {
                required property var modelData

                width: wholeGrid.cellWidth - 12
                height: wholeGrid.cellHeight
                verticalAlignment: Text.AlignVCenter
                text: modelData
                textFormat: Text.PlainText
                color: wholeMouse.containsMouse ? rootTriageNeighbourhood.tt.accentColor : rootTriageNeighbourhood.tt.dimColor
                font.pixelSize: rootTriageNeighbourhood.tt.smallPixelSize
                font.underline: wholeMouse.containsMouse
                elide: Text.ElideRight

                MouseArea {
                    id: wholeMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootTriageNeighbourhood.picked(parent.modelData)
                }
            }
        }

        // A thin hint of how far down the list goes.
        Rectangle {
            visible: wholeGrid.contentHeight > wholeGrid.height
            anchors.right: parent.right
            y: wholeGrid.y + wholeGrid.visibleArea.yPosition * wholeGrid.height
            width: 3
            height: Math.max(20, wholeGrid.visibleArea.heightRatio * wholeGrid.height)
            radius: 1.5
            color: rootTriageNeighbourhood.tt.lineColor
        }
    }
}
