import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../Services"
import "../"

Rectangle {
    id: root

    Layout.preferredWidth: Variables.volumeWidth
    Layout.preferredHeight: Variables.volumeHeight
    radius: Variables.radius
    color: Variables.backgroundColorUI
    border.color: Variables.borderColor
    border.width: Variables.borderWidth

    readonly property real currentLevel: Math.max(0.0, Math.min(1.0, BrightnessService.level))
    readonly property string brightnessIcon: {
        if (currentLevel < 0.34) return "󰃞";
        if (currentLevel < 0.67) return "󰃟";
        return "󰃠";
    }

    Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
    Behavior on border.color { ColorAnimation { duration: Variables.fadeAnimation } }

    ColumnLayout {
        anchors {
            fill: parent
            topMargin: Variables.scaled(10)
            bottomMargin: Variables.scaled(10)
            leftMargin: Variables.scaled(6)
            rightMargin: Variables.scaled(6)
        }

        spacing: Variables.scaled(8)

        Text {
            id: valueLabel

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
            text: Math.round(root.currentLevel * 100) + "%"
            font.pixelSize: Variables.fontSize * 0.65
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            color: brightnessSlider.pressed ? Variables.iconColor : Variables.textColor
            scale: brightnessSlider.pressed ? 1.08 : 1.0

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on scale {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.5
                }
            }
        }

        Slider {
            id: brightnessSlider

            readonly property real pillTrackWidth: Variables.scaled(30)
            property real pillHandleThickness: pressed ? Variables.scaled(4) : Variables.scaled(6)
            property real pillHandleLength: pressed ? pillTrackWidth + Variables.scaled(12) : pillTrackWidth + Variables.scaled(8)
            readonly property real pillTrackGap: Variables.scaled(4)
            readonly property real pillInnerCorner: Variables.scaled(5)
            property real smoothVisualPos: visualPosition

            Behavior on pillHandleThickness { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on pillHandleLength {
                NumberAnimation {
                    duration: 220
                    easing.type: pressed ? Easing.OutCubic : Easing.OutBack
                    easing.overshoot: 1.6
                }
            }
            Behavior on smoothVisualPos {
                enabled: !brightnessSlider.pressed
                NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
            }

            Layout.fillHeight: true
            Layout.alignment: Qt.AlignHCenter
            padding: 0
            implicitWidth: pillTrackWidth + Variables.scaled(12)
            implicitHeight: Variables.sliderTrackHeight

            orientation: Qt.Vertical
            from: 0.0
            to: 1.0
            hoverEnabled: true

            value: root.currentLevel

            onMoved: {
                BrightnessService.setBrightness(value)
            }

            background: Item {
                x: brightnessSlider.leftPadding + brightnessSlider.availableWidth / 2 - width / 2
                y: brightnessSlider.topPadding
                implicitWidth: brightnessSlider.pillTrackWidth
                implicitHeight: Variables.sliderTrackHeight
                width: implicitWidth
                height: brightnessSlider.availableHeight

                readonly property real handleTop: brightnessSlider.smoothVisualPos * (height - brightnessSlider.pillHandleThickness)
                readonly property real inactiveBottom: Math.max(0, handleTop - brightnessSlider.pillTrackGap)
                readonly property real activeTop: Math.min(height, handleTop + brightnessSlider.pillHandleThickness + brightnessSlider.pillTrackGap)

                Rectangle {
                    id: inactiveTrack
                    anchors.top: parent.top
                    width: parent.width
                    height: parent.inactiveBottom
                    visible: height > 1
                    topLeftRadius: width / 2
                    topRightRadius: width / 2
                    bottomLeftRadius: brightnessSlider.pillInnerCorner
                    bottomRightRadius: brightnessSlider.pillInnerCorner
                    color: Variables.uiColor

                    Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
                }

                Rectangle {
                    id: activeTrack
                    y: parent.activeTop
                    width: parent.width
                    height: Math.max(0, parent.height - parent.activeTop)
                    visible: height > 1
                    topLeftRadius: brightnessSlider.pillInnerCorner
                    topRightRadius: brightnessSlider.pillInnerCorner
                    bottomLeftRadius: width / 2
                    bottomRightRadius: width / 2
                    color: Variables.iconColor

                    Behavior on color { ColorAnimation { duration: 160 } }
                }
            }

            handle: Rectangle {
                x: brightnessSlider.leftPadding + brightnessSlider.availableWidth / 2 - width / 2
                y: brightnessSlider.topPadding + brightnessSlider.smoothVisualPos * (brightnessSlider.availableHeight - height)
                implicitWidth: brightnessSlider.pillHandleLength
                implicitHeight: brightnessSlider.pillHandleThickness
                width: implicitWidth
                height: implicitHeight
                radius: height / 2
                color: brightnessSlider.pressed ? Qt.lighter(Variables.iconColor, 1.15) : Variables.iconColor

                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }

        Rectangle {
            id: brightnessBadge

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Variables.scaled(40)
            Layout.preferredHeight: Variables.scaled(40)

            radius: width / 2
            color: Variables.iconColor
            scale: brightnessSlider.pressed ? 1.06 : 1.0

            Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
            Behavior on scale {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.5
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.brightnessIcon
                font.pixelSize: Variables.fontSize
                color: Variables.uiColor
                rotation: root.currentLevel * 180

                Behavior on rotation {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: (mouse) => mouse.accepted = false
        onWheel: (wheel) => {
            let step = 0.05;
            let delta = wheel.angleDelta.y > 0 ? step : -step;
            let newValue = Math.max(brightnessSlider.from, Math.min(brightnessSlider.to, BrightnessService.level + delta));
            BrightnessService.setBrightness(newValue);
        }
    }
}
