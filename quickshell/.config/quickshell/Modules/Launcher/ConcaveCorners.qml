import QtQuick
import QtQuick.Shapes
import "../../"

Item {
    id: root

    Shape {
        id: bottomLeftConcave
        readonly property real cornerSize: Math.max(0, Math.min(Variables.radius, Math.min(root.width, root.height)))
        visible: cornerSize > 0
        width: cornerSize
        height: cornerSize
        anchors.bottom: parent.bottom
        anchors.right: parent.left
        anchors.bottomMargin: Variables.borderWidth * 4

        ShapePath {
            fillColor: Variables.uiColor
            strokeWidth: 0
            PathMove { x: bottomLeftConcave.cornerSize; y: bottomLeftConcave.cornerSize }
            PathLine { x: bottomLeftConcave.cornerSize; y: 0 }
            PathArc { x: 0; y: bottomLeftConcave.cornerSize; radiusX: bottomLeftConcave.cornerSize; radiusY: bottomLeftConcave.cornerSize; direction: PathArc.Clockwise }
            PathLine { x: bottomLeftConcave.cornerSize; y: bottomLeftConcave.cornerSize }
        }
    }

    Shape {
        id: bottomRightConcave
        readonly property real cornerSize: Math.max(0, Math.min(Variables.radius, Math.min(root.width, root.height)))
        visible: cornerSize > 0
        width: cornerSize
        height: cornerSize
        anchors.bottom: parent.bottom
        anchors.left: parent.right
        anchors.bottomMargin: Variables.borderWidth * 4

        ShapePath {
            fillColor: Variables.uiColor
            strokeWidth: 0
            PathMove { x: 0; y: bottomRightConcave.cornerSize }
            PathLine { x: 0; y: 0 }
            PathArc { x: bottomRightConcave.cornerSize; y: bottomRightConcave.cornerSize; radiusX: bottomRightConcave.cornerSize; radiusY: bottomRightConcave.cornerSize; direction: PathArc.Counterclockwise }
            PathLine { x: 0; y: bottomRightConcave.cornerSize }
        }
    }
}
