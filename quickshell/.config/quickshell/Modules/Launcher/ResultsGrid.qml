import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../"

GridView {
    id: root

    signal resultActivated(string type, string data, string extra)

    clip: true

    delegate: Item {
        width: root.cellWidth
        height: root.cellHeight

        Rectangle {
            anchors.fill: parent
            anchors.margins: Variables.spacing / 2
            color: index === root.currentIndex ? Variables.lockscreenColor : "transparent"
            radius: Variables.radius

            Text {
                anchors.centerIn: parent
                text: model.actionData || ""
                color: index === root.currentIndex ? Variables.uiColor : Variables.textColor
                font.pixelSize: Variables.fontSize * 1.5
            }

            ToolTip.visible: mouseArea.containsMouse
            ToolTip.text: model.displayTitle || ""
            ToolTip.delay: 300

            Behavior on color {
                ColorAnimation {duration: Variables.fadeAnimation / 1.5}
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                root.resultActivated(model.resultType, model.actionData, model.extraData || "")
            }
        }
    }
}
