import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../"

ListView {
    id: root

    property string searchMode: "apps"
    property real itemHeight: Variables.fontSize * 2.5

    signal resultActivated(string type, string data, string extra)

    clip: true

    delegate: Item {
        width: root.width
        height: root.searchMode === "clipboard" ? Variables.fontSize * 3.4 : root.itemHeight

        Rectangle {
            anchors.fill: parent
            color: index === root.currentIndex ? Variables.lockscreenColor : "transparent"
            radius: Variables.radius

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Variables.spacing
                anchors.rightMargin: Variables.spacing
                spacing: Variables.spacing * 2

                Image {
                    readonly property real iconSize: root.searchMode === "clipboard"
                        ? Variables.fontSize * 2.4 : Variables.fontSize * 1.5

                    Layout.preferredWidth: iconSize
                    Layout.preferredHeight: iconSize
                    Layout.alignment: Qt.AlignVCenter
                    visible: (model.displayIcon || "") !== "" && (model.displayGlyph || "") === ""
                    source: model.displayIcon.startsWith("/") ? "file://" + model.displayIcon : (model.displayIcon ? Quickshell.iconPath(model.displayIcon, "help-contents") : "")
                    fillMode: Image.PreserveAspectFit
                }

                Text {
                    Layout.preferredWidth: Variables.fontSize * 1.5
                    Layout.alignment: Qt.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    visible: (model.displayGlyph || "") !== ""
                    text: model.displayGlyph || ""
                    color: index === root.currentIndex ? Variables.uiColor : Variables.iconColor
                    font.pixelSize: Variables.fontSize * 1.2
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: model.displayTitle || ""
                    color: index === root.currentIndex ? Variables.uiColor : Variables.textColor
                    font.pixelSize: Variables.fontSize
                    elide: Text.ElideRight

                    Behavior on color {
                        ColorAnimation {duration: Variables.fadeAnimation / 1.5}
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    visible: (model.displayBadge || "") !== ""
                    text: model.displayBadge || ""
                    color: index === root.currentIndex ? Variables.uiColor : Variables.borderColor
                    font.pixelSize: Variables.fontSize * 0.78
                }
            }

            Behavior on color {
                ColorAnimation {duration: Variables.fadeAnimation / 1.5}
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.resultActivated(model.resultType, model.actionData, model.extraData || "")
            }
        }
    }
}
