import Quickshell
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick.Shapes
import "../"

Rectangle {
    id: workspaces

    Layout.alignment: Qt.AlignTop
    implicitHeight: rowLayout.implicitHeight + Variables.height + Variables.borderWidth * 4
    implicitWidth: Variables.workspacesHidden ? 0 : rowLayout.implicitWidth + Variables.width
    color: Variables.uiColor
    topLeftRadius: 0
    topRightRadius: 0
    bottomLeftRadius: 0
    bottomRightRadius: Variables.radius

    readonly property bool hasSpecialWindows: {
        let hasWin = false;
        let windows = Hyprland.toplevels.values;
        for (let i = 0; i < windows.length; i++) {
            let win = windows[i];
            if (win.workspace && win.workspace.name.startsWith("special:")) {
                hasWin = true;
                break;
            }
        }
        return hasWin;
    }

    Behavior on implicitWidth {
        NumberAnimation { id: widthAnim; duration: Variables.workspacesHidden ? Variables.activeDurationUI * 0.64 : Variables.activeDurationUI; easing.type: Variables.activeAnimationUI }
    }

    Behavior on implicitHeight {
        NumberAnimation { duration: Variables.workspacesHidden ? Variables.activeDurationUI : Variables.activeDurationUI * 0.64; easing.type: Variables.activeAnimationUI }
    }
  
    Shape {
        id: rightConcave
        
        anchors.top: parent.top
        anchors.left: parent.right
        anchors.topMargin: Variables.frameBorderWidth

        readonly property real cornerSize: Math.max(0, Math.min(Variables.radius, Math.min(parent.width, Math.max(0, parent.height - anchors.topMargin))))
        visible: cornerSize > 0

        width: cornerSize
        height: cornerSize

        ShapePath {
            fillColor: workspaces.color
            strokeWidth: 0

            PathMove { x: 0; y: 0 }
            PathLine { x: 0; y: rightConcave.cornerSize }
            PathArc {
                x: rightConcave.cornerSize; y: 0
                radiusX: rightConcave.cornerSize
                radiusY: rightConcave.cornerSize
                direction: PathArc.Clockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }

    Shape {
        id: bottomLeftConcave
        
        anchors.top: parent.bottom
        anchors.left: parent.left
        anchors.leftMargin: Variables.frameBorderWidth

        readonly property real cornerSize: Math.max(0, Math.min(Variables.radius, Math.min(Math.max(0, parent.width - anchors.leftMargin), parent.height)))
        visible: cornerSize > 0

        width: cornerSize
        height: cornerSize

        ShapePath {
            fillColor: workspaces.color
            strokeWidth: 0

            PathMove { x: 0; y: 0 }
            PathLine { x: 0; y: bottomLeftConcave.cornerSize }
            PathArc {
                x: bottomLeftConcave.cornerSize; y: 0
                radiusX: bottomLeftConcave.cornerSize
                radiusY: bottomLeftConcave.cornerSize
                direction: PathArc.Clockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }

    Rectangle {
        id: focusIndicator

        readonly property int activeId: Hyprland.focusedWorkspace?.id ?? 1
        readonly property bool hasTarget: activeId >= 1 && activeId <= wsRepeater.count
        readonly property Item targetItem: hasTarget ? wsRepeater.itemAt(activeId - 1) : null
        property real lastX: 0

        anchors.verticalCenter: parent.verticalCenter
        x: targetItem ? (rowLayout.x + targetItem.x) - ((width - targetItem.width) / 2) : lastX
        onXChanged: if (targetItem) lastX = x
        implicitHeight: Variables.circleHeight
        implicitWidth: Variables.circleWidth
        color: targetItem ? Variables.borderColor : "transparent"
        radius: Variables.circleRadius
        border.width: Variables.borderWidth
        border.color: Variables.borderColor
        visible: !Variables.workspacesHidden

        Behavior on x {
            NumberAnimation { duration: Variables.activeDurationUI * 0.64; easing.type: Variables.activeAnimationUI }
        }
    }

    RowLayout {
        id: rowLayout
        visible: !Variables.workspacesHidden

        anchors {
            fill: parent
            leftMargin: Variables.leftMargin
            rightMargin: Variables.rightMargin
        }
        spacing: Variables.spacing
        
        Repeater {
            id: wsRepeater
            model: Variables.workspaceCount

            Text {
                readonly property int wsId: index + 1
                
                readonly property bool isOccupied: {
                    let occupied = false;
                    let workspaces = Hyprland.workspaces.values; 
                    for (let i = 0; i < workspaces.length; i++) {
                        if (workspaces[i].id === wsId) {
                            occupied = true; 
                            break;
                        }
                    }
                    return occupied;
                }

                text: wsId
                color: isOccupied ? Variables.textColor : Variables.backgroundColorUI
                font.pixelSize: Variables.fontSize

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch('hl.dsp.focus({ workspace = "' + wsId + '" })')
                }
            }
        }

        Item {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: specialWorkspace.width
            Layout.preferredHeight: 0
            visible: hasSpecialWindows

            Rectangle {
                id: specialWorkspace
                anchors.centerIn: parent

                width: Variables.circleWidth
                height: Variables.circleHeight
                color: Variables.borderColor
                radius: Variables.circleRadius
                
                Text { text: "S"; anchors.centerIn: parent; color: Variables.textColor; font.pixelSize: Variables.fontSize }
            }
        }
    }
}
