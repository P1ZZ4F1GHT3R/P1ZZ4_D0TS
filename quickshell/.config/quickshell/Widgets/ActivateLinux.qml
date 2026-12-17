import Quickshell
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Io
import "../"


Rectangle {
    implicitHeight: textColumn.implicitHeight
    implicitWidth: textColumn.implicitWidth

    color: "transparent"

    ColumnLayout {
        id: textColumn

        anchors.fill: parent
        spacing: Variables.scaled(2)

        Text {
            text: "Activate Linux"
            font.pixelSize: Variables.fontSize * 2
            font.weight: Font.DemiBold
            color: Variables.textColor
            opacity: 0.5
            style: Text.Outline
            styleColor: Variables.shadowColor
        }
        Text {
            text: "Go to settings to activate Linux"
            font.pixelSize: Variables.fontSize
            font.weight: Font.Medium
            color: Variables.textColor
            opacity: 0.5
            style: Text.Outline
            styleColor: Variables.shadowColor
        }
    }
}
