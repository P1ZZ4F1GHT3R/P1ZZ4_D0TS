import QtQuick
import QtQuick.Layouts
import "../Services"
import "../"

Rectangle {
    id: pill

    readonly property bool isHidden: Variables.systemHidden || Variables.lockScreen || !Variables.screenTimeBarIndicator || !Variables.screenTimeEnabled
    readonly property bool overLimit: ScreenTimeService.overallLimitSeconds > 0
        && ScreenTimeService.liveTotalSeconds >= ScreenTimeService.overallLimitSeconds

    Layout.alignment: Qt.AlignTop
    Layout.topMargin: Variables.borderWidth * 6 + Variables.topMargin
    implicitHeight: Variables.circleHeight * 1.3
    implicitWidth: isHidden ? 0 : (pillRow.implicitWidth + Variables.spacing * 1.75)

    color: Variables.screenTimeOpen ? Variables.iconColor : Variables.uiColor
    radius: Variables.radius
    border.color: (pillMouse.containsMouse || Variables.screenTimeOpen || pill.overLimit)
        ? Variables.iconColor
        : Variables.borderColor
    border.width: Variables.borderWidth
    clip: true

    opacity: isHidden ? 0.0 : (pillMouse.containsMouse ? 0.92 : 1.0)
    scale: isHidden ? 0.0 : (pillMouse.pressed ? 0.93 : (pillMouse.containsMouse ? 1.04 : 1.0))
    visible: opacity > 0.001
    enabled: !isHidden

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Variables.activeDurationUI * 0.55
            easing.type: Easing.OutCubic
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: pill.isHidden ? Variables.activeDurationUI * 0.5 : Variables.activeDurationUI * 0.64
            easing.type: Variables.activeAnimationUI
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Variables.fadeAnimation
            easing.type: Easing.OutCubic
        }
    }

    Behavior on border.color { ColorAnimation { duration: 140 } }
    Behavior on color { ColorAnimation { duration: 140 } }

    RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: Variables.spacing * 0.45

        Text {
            text: "󰔟"
            color: Variables.screenTimeOpen ? Variables.uiColor : Variables.iconColor
            font.pixelSize: Variables.fontSize * 0.95
            Layout.alignment: Qt.AlignVCenter

            Behavior on color { ColorAnimation { duration: 140 } }
        }

        Text {
            text: ScreenTimeService.formatTime(ScreenTimeService.liveTotalSeconds)
            color: Variables.screenTimeOpen ? Variables.uiColor : Variables.textColor
            font.pixelSize: Variables.fontSize * 0.85
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            Layout.alignment: Qt.AlignVCenter

            Behavior on color { ColorAnimation { duration: 140 } }
        }

        Rectangle {
            visible: ScreenTimeService.overallLimitSeconds > 0
            Layout.preferredWidth: Variables.scaled(6)
            Layout.preferredHeight: Variables.scaled(6)
            Layout.alignment: Qt.AlignVCenter
            radius: width / 2
            color: pill.overLimit
                ? (Variables.screenTimeOpen ? Variables.uiColor : Variables.buttonColor)
                : (Variables.screenTimeOpen ? Variables.uiColor : Variables.iconColor)
            opacity: pill.overLimit ? 1.0 : 0.7
        }
    }

    MouseArea {
        id: pillMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Variables.toggleScreenTime()
    }
}
