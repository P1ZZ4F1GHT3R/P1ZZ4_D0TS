import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../"

RowLayout {
    id: root
    spacing: Variables.spacing
    implicitWidth: parent ? parent.width : 300
    implicitHeight: Variables.settingsToggleControlHeight

    property string label: ""
    property string description: ""
    property bool checkedState: false
    signal valueChanged(bool newValue)

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Variables.settingsControlTextSpacing

        Text {
            text: root.label
            Layout.fillWidth: true
            font.pixelSize: Variables.fontSize * 0.9
            font.weight: Font.DemiBold
            color: Variables.textColor
            elide: Text.ElideRight
        }

        Text {
            visible: root.description.length > 0
            text: root.description
            Layout.fillWidth: true
            font.pixelSize: Variables.fontSize * 0.68
            color: Variables.textColor
            opacity: 0.78
            wrapMode: Text.WordWrap
        }
    }

    Switch {
        id: control
        checked: root.checkedState
        hoverEnabled: true
        onCheckedChanged: {
            if (checked !== root.checkedState) {
                root.valueChanged(checked)
            }
        }

        TapHandler {
            cursorShape: Qt.PointingHandCursor
        }

        SettingsToolTip {
            visible: control.hovered && !control.activeFocus
            text: "Turn " + root.label + " " + (control.checked ? "off" : "on") + ". " + root.description
        }

        indicator: Rectangle {
            id: track
            implicitWidth: Variables.settingsToggleTrackWidth
            implicitHeight: Variables.settingsToggleTrackHeight
            x: control.leftPadding
            y: parent.height / 2 - height / 2
            radius: height / 2
            color: control.checked ? Variables.iconColor
                : control.hovered ? Qt.lighter(Variables.backgroundColorUI, 1.08) : Variables.backgroundColorUI
            border.color: control.checked ? Variables.iconColor
                : control.hovered ? Variables.iconColor : Variables.borderColor
            border.width: Variables.borderWidth

            Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
            Behavior on border.color { ColorAnimation { duration: Variables.fadeAnimation } }

            Rectangle {
                id: knob
                property real knobSize: Variables.settingsToggleHandleSize
                x: control.checked
                    ? parent.width - knob.knobSize - Variables.settingsToggleHandleInset
                    : Variables.settingsToggleHandleInset
                y: (parent.height - knob.knobSize) / 2
                width: knob.knobSize
                height: knob.knobSize
                radius: width / 2
                color: control.checked ? Variables.backgroundColorUI : Variables.textColor
                scale: control.pressed ? 0.86 : 1.0

                Behavior on x {
                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.25
                    }
                }
                Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
                Behavior on scale {
                    NumberAnimation {
                        duration: control.pressed ? 90 : 220
                        easing.type: control.pressed ? Easing.OutCubic : Easing.OutBack
                        easing.overshoot: 1.6
                    }
                }
            }
        }
    }
}
