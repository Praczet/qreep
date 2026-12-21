import QtQuick

// The projects with the latest commits, each with its last weeks as a wave. They share
// one scale, so the widest wave is where the work went.
Column {
    id: rootPlacesRecent

    required property QtObject theme
    required property QtObject service
    required property QtObject numbers

    readonly property QtObject pt: theme.modules.places
    readonly property var rows: numbers.latestProjects(service.projects, service.summaries, pt.recentProjects).map(project => ({
                project: project,
                time: service.summaries[project.id].lastCommitTime,
                weeks: numbers.year(service.summaries[project.id].recentCommits, pt.recentWeeks, new Date())
            }))
    readonly property int peak: Math.max(1, ...rows.map(row => row.weeks.peak))

    Repeater {
        model: rootPlacesRecent.rows

        Rectangle {
            id: row

            required property var modelData

            width: rootPlacesRecent.width
            height: rootPlacesRecent.pt.recentRowHeight
            radius: rootPlacesRecent.pt.rowRadius
            color: mouse.containsMouse ? rootPlacesRecent.pt.hoveredRowColor : "transparent"

            PlacesIcon {
                id: icon

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                source: rootPlacesRecent.service.iconSource(row.modelData.project)
                glyph: row.modelData.project.icon
                tint: row.modelData.project.tint !== false
                name: row.modelData.project.name
                color: rootPlacesRecent.pt.primaryTextColor
                fontFamily: rootPlacesRecent.theme.iconFontFamily
            }

            Text {
                anchors {
                    left: icon.right
                    leftMargin: 12
                    right: wave.left
                    rightMargin: 12
                    verticalCenter: parent.verticalCenter
                }
                text: row.modelData.project.name
                textFormat: Text.PlainText
                color: rootPlacesRecent.pt.primaryTextColor
                font.pixelSize: rootPlacesRecent.pt.rowPixelSize
                elide: Text.ElideRight
            }

            PlacesWave {
                id: wave

                anchors {
                    right: age.left
                    verticalCenter: parent.verticalCenter
                }
                width: row.width * 0.42
                height: row.height - 4
                numbers: rootPlacesRecent.numbers
                counts: row.modelData.weeks.counts
                peak: rootPlacesRecent.peak
                margin: 4
                thickness: 2
                tone: rootPlacesRecent.pt.accentColor
            }

            Text {
                id: age

                anchors {
                    right: parent.right
                    rightMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                width: 44
                horizontalAlignment: Text.AlignRight
                text: rootPlacesRecent.service.ago(row.modelData.time)
                color: rootPlacesRecent.pt.secondaryTextColor
                font.pixelSize: rootPlacesRecent.pt.quietPixelSize
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rootPlacesRecent.service.selectProject(row.modelData.project.id)
            }
        }
    }
}
