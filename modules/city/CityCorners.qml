import QtQuick
import QtQuick.Shapes

// The four corners of a camera's frame.
Shape {
    id: rootCityCorners

    required property color tone
    property real arm: 10

    ShapePath {
        strokeWidth: 1.6
        strokeColor: rootCityCorners.tone
        fillColor: "transparent"

        PathSvg {
            path: `M0 ${rootCityCorners.arm}V0H${rootCityCorners.arm}M${rootCityCorners.width - rootCityCorners.arm} 0H${rootCityCorners.width}V${rootCityCorners.arm}M${rootCityCorners.width} ${rootCityCorners.height - rootCityCorners.arm}V${rootCityCorners.height}H${rootCityCorners.width - rootCityCorners.arm}M${rootCityCorners.arm} ${rootCityCorners.height}H0V${rootCityCorners.height - rootCityCorners.arm}`
        }
    }
}
