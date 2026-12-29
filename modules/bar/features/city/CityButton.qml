import QtQuick
import QtQuick.Shapes
import "../../../../components" as Components

// A small skyline that opens the city page. Drawn on whole pixels, 30 x 22.
Components.QreepModule {
    id: rootCityButton

    readonly property color tone: theme.modules.bar.primaryTextColor
    // Left and top of each window, two pixels square.
    readonly property var windows: [[8, 10], [8, 14], [8, 18], [15, 15], [15, 19], [21, 12], [21, 16]]

    tooltipTitle: "City"
    tooltipContent: "Why the city on the wallpaper looks as it does"

    Item {
        width: 30
        height: 22

        // The buildings behind, and the tower.
        Shape {
            anchors.fill: parent

            ShapePath {
                strokeWidth: -1
                fillColor: Qt.alpha(rootCityButton.tone, 0.45)

                PathSvg {
                    path: "M2 22V11H7V22ZM12 22V5H14V0H15V5H17V22ZM24 22V9H29V22Z"
                }
            }
        }

        Shape {
            anchors.fill: parent

            ShapePath {
                strokeWidth: -1
                fillColor: rootCityButton.tone

                PathSvg {
                    path: "M0 22V15H5V22ZM6 22V7H12V22ZM13 22V12H18V22ZM19 22V9L25 6V22ZM26 22V16H30V22Z"
                }
            }
        }

        Repeater {
            model: rootCityButton.windows

            Rectangle {
                required property var modelData

                x: modelData[0]
                y: modelData[1]
                width: 2
                height: 2
                color: rootCityButton.theme.modules.bar.pill.backgroundColor
            }
        }
    }
}
