import QtQuick
import QtQuick.Shapes
import "../"

Shape {
    id: screenBorder

    antialiasing: true

    property real borderWidth: Variables.frameBorderWidth
    property real cornerRadius: Variables.radius
    property color frameColor: Variables.uiColor

    ShapePath {
        fillColor: screenBorder.frameColor
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill

        startX: 0
        startY: 0
        PathLine { x: screenBorder.width; y: 0 }
        PathLine { x: screenBorder.width; y: screenBorder.height }
        PathLine { x: 0; y: screenBorder.height }
        PathLine { x: 0; y: 0 }

        PathMove { x: screenBorder.borderWidth + screenBorder.cornerRadius; y: screenBorder.borderWidth }
        PathLine { x: screenBorder.width - screenBorder.borderWidth - screenBorder.cornerRadius; y: screenBorder.borderWidth }
        PathArc { x: screenBorder.width - screenBorder.borderWidth; y: screenBorder.borderWidth + screenBorder.cornerRadius; radiusX: screenBorder.cornerRadius; radiusY: screenBorder.cornerRadius }
        PathLine { x: screenBorder.width - screenBorder.borderWidth; y: screenBorder.height - screenBorder.borderWidth - screenBorder.cornerRadius }
        PathArc { x: screenBorder.width - screenBorder.borderWidth - screenBorder.cornerRadius; y: screenBorder.height - screenBorder.borderWidth; radiusX: screenBorder.cornerRadius; radiusY: screenBorder.cornerRadius }
        PathLine { x: screenBorder.borderWidth + screenBorder.cornerRadius; y: screenBorder.height - screenBorder.borderWidth }
        PathArc { x: screenBorder.borderWidth; y: screenBorder.height - screenBorder.borderWidth - screenBorder.cornerRadius; radiusX: screenBorder.cornerRadius; radiusY: screenBorder.cornerRadius }
        PathLine { x: screenBorder.borderWidth; y: screenBorder.borderWidth + screenBorder.cornerRadius }
        PathArc { x: screenBorder.borderWidth + screenBorder.cornerRadius; y: screenBorder.borderWidth; radiusX: screenBorder.cornerRadius; radiusY: screenBorder.cornerRadius }
    }
}
