import QtQuick
import "../../components"

// The page: one diagram of the file. The diagram, its code and the eye are QyDiagramDesk.
//
// No Quickshell in here, so it can be drawn without the shell. `service` remembers
// {file, at, currentKey, error}, so a diagram you left comes back as it was.
Item {
    id: rootByMySoulBody

    required property QtObject st
    required property QtObject service
    required property QreepEntrance entrance
    // The code beside the diagram. It is remembered.
    property bool coded: false

    readonly property var diagrams: service.file ? service.file.diagrams : []
    readonly property var diagram: diagrams[service.at] || ({ title: service.file ? service.file.title : "", code: "", nodes: [], edges: [], lanes: [], problems: [] })
    readonly property int current: desk.current
    readonly property string complaint: service.error || diagram.problems.join("\n")

    signal codedPicked(bool coded)
    signal closeRequested
    signal editRequested
    signal mapRequested

    focus: true
    clip: true

    Item {
        id: page

        anchors.fill: parent
        layer.enabled: help.presence > 0
        layer.effect: QySoften {
            amount: help.presence
        }

        QyDiagramDesk {
            id: desk

            anchors.fill: parent
            st: rootByMySoulBody.st
            diagram: rootByMySoulBody.diagram
            startKey: rootByMySoulBody.service.currentKey
            coded: rootByMySoulBody.coded
            covered: help.presence > 0 || atlas.showing
            unrolls: !atlas.showing
            headRoom: rootByMySoulBody.st.headRoom
            margin: rootByMySoulBody.st.margin
            presence: atlas.showing ? 0 : rootByMySoulBody.entrance.shown(1)

            onWent: key => rootByMySoulBody.service.currentKey = key
            onCodedPicked: coded => rootByMySoulBody.codedPicked(coded)
        }

        ByMySoulAtlas {
            id: atlas

            anchors.fill: parent
            st: rootByMySoulBody.st
            diagrams: rootByMySoulBody.diagrams
            at: rootByMySoulBody.service.at
            landing: ({ x: desk.stage.x + desk.stage.pictureMiddle.x, y: desk.stage.pictureMiddle.y, zoom: desk.stage.zoom })

            onPicked: at => {
                rootByMySoulBody.service.currentKey = "";
                rootByMySoulBody.service.at = at;
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 34
            spacing: 4
            opacity: rootByMySoulBody.entrance.shown(0)

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: atlas.opened ? rootByMySoulBody.service.file.title : rootByMySoulBody.diagram.title
                color: rootByMySoulBody.st.textColor
                font.pixelSize: rootByMySoulBody.st.titlePixelSize
                font.weight: Font.ExtraLight
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: rootByMySoulBody.diagrams.length > 1
                textFormat: Text.PlainText
                text: atlas.opened ? rootByMySoulBody.diagrams.length + " diagrams" : rootByMySoulBody.service.at + 1 + " of " + rootByMySoulBody.diagrams.length
                color: rootByMySoulBody.st.faintColor
                font.pixelSize: rootByMySoulBody.st.hintPixelSize
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 26
            width: Math.min(parent.width - 120, 1100)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            opacity: rootByMySoulBody.entrance.shown(2) * (rootByMySoulBody.complaint || atlas.opened || rootByMySoulBody.current < 0 ? 1 : 0)
            text: rootByMySoulBody.complaint || (atlas.opened ? "arrows walk  ·  enter  go there  ·  t or esc  back" : "arrows walk  ·  c code  ·  e edit" + (rootByMySoulBody.diagrams.length > 1 ? "  ·  tab next diagram  ·  t contents" : "") + "  ·  f1 all keys  ·  esc")
            color: rootByMySoulBody.complaint ? rootByMySoulBody.st.errorColor : rootByMySoulBody.st.faintColor
            font.pixelSize: rootByMySoulBody.st.hintPixelSize
        }
    }

    ByMySoulHelp {
        id: help

        anchors.fill: parent
        st: rootByMySoulBody.st
    }

    Keys.onPressed: event => {
        event.accepted = true;
        if (event.key === Qt.Key_F1)
            help.open();
        else if (event.key === Qt.Key_Escape)
            closeRequested();
        else if (event.key === Qt.Key_E)
            editRequested();
        else if (event.key === Qt.Key_T)
            openContents();
        else if (event.key === Qt.Key_M)
            mapRequested();
        else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
            turn(event.key === Qt.Key_Tab ? 1 : -1);
        else
            event.accepted = desk.press(event);
    }

    function openContents() {
        if (diagrams.length === 0)
            return;
        desk.stage.go(-1);
        atlas.open();
    }

    function turn(step) {
        if (diagrams.length < 2)
            return;
        service.currentKey = "";
        service.at = (service.at + step + diagrams.length) % diagrams.length;
    }
}
