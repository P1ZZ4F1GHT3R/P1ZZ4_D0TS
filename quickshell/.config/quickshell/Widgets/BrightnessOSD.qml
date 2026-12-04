import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../Services"
import "../"

RowLayout {
    id: root

    readonly property real currentLevel: Math.max(0.0, Math.min(1.0, BrightnessService.level))
    readonly property string brightnessIcon: {
        if (currentLevel < 0.34) return "󰃞";
        if (currentLevel < 0.67) return "󰃟";
        return "󰃠";
    }
    readonly property bool isInteracting: osdHover.hovered || osdSlider.pressed || iconMouse.containsMouse

    onIsInteractingChanged: {
        if (isInteracting) {
            osdTimer.stop();
        } else if (Variables.brightnessOSD) {
            osdTimer.restart();
        }
    }

    implicitWidth: osdContent.implicitWidth
    implicitHeight: osdContent.implicitHeight

    Layout.preferredWidth: visible ? implicitWidth : 0
    Layout.preferredHeight: visible ? implicitHeight : 0

    function cancelOsd() {
        osdTimer.stop();
        Variables.brightnessOSD = false;
    }

    Timer {
        id: startupDelay
        interval: 1000
        running: true
    }

    Connections {
        target: BrightnessService
        ignoreUnknownSignals: true

        function onLevelChanged() { root.triggerOsd() }
    }

    Connections {
        target: Variables
        function onBrightnessOSDChanged() {
            if (!Variables.brightnessOSD) {
                osdTimer.stop();
            }
        }
    }

    Timer {
        id: osdTimer
        interval: 1500
        onTriggered: {
            if (root.isInteracting) {
                osdTimer.restart();
                return;
            }
            Variables.brightnessOSD = false;
            Variables.expandedState = Variables.osdPreExpanded;
            Variables.osdPreExpanded = false;
        }
    }

    function triggerOsd() {
        if (startupDelay.running || Variables.lockScreen || Variables.powerMenu) return;

        if (!Variables.volumeOSD && !Variables.brightnessOSD) {
            Variables.osdPreExpanded = Variables.expandedState;
        }

        Variables.volumeOSD = false;
        Variables.expandedState = false;
        Variables.brightnessOSD = true;

        if (!root.isInteracting) {
            osdTimer.restart();
        }
    }

    RowLayout {
        id: osdContent
        spacing: Variables.scaled(12)

        HoverHandler {
            id: osdHover
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (event) => {
                let step = (event.modifiers & Qt.ShiftModifier) ? 0.01 : 0.05;
                let delta = event.angleDelta.y > 0 ? step : -step;
                let newValue = Math.max(osdSlider.from, Math.min(osdSlider.to, BrightnessService.level + delta));
                BrightnessService.setBrightness(newValue);
                if (!root.isInteracting) {
                    osdTimer.restart();
                }
            }
        }

        Rectangle {
            id: iconBadge

            Layout.preferredWidth: Variables.scaled(32)
            Layout.preferredHeight: Variables.scaled(32)
            Layout.alignment: Qt.AlignVCenter

            radius: width / 2
            color: Qt.alpha(Variables.iconColor, iconMouse.containsMouse ? 0.32 : 0.2)
            scale: iconMouse.pressed ? 0.88 : 1.0

            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on scale {
                NumberAnimation {
                    duration: iconMouse.pressed ? 90 : 240
                    easing.type: iconMouse.pressed ? Easing.OutCubic : Easing.OutBack
                    easing.overshoot: 1.6
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.brightnessIcon
                font.pixelSize: Variables.fontSize * 0.95
                color: Variables.iconColor
                rotation: root.currentLevel * 180

                Behavior on rotation {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }
            }

            MouseArea {
                id: iconMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    BrightnessService.setBrightness(root.currentLevel > 0.5 ? 0.25 : 0.75);
                }
            }
        }

        Slider {
            id: osdSlider

            readonly property real pillTrackHeight: Variables.scaled(16)
            property real pillHandleWidth: pressed ? Variables.scaled(4) : Variables.scaled(5)
            property real pillHandleHeight: pressed ? Variables.scaled(28) : Variables.scaled(24)
            readonly property real pillTrackGap: Variables.scaled(4)
            readonly property real pillInnerCorner: Variables.scaled(4)
            property real smoothVisualPos: visualPosition

            Behavior on pillHandleWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on pillHandleHeight {
                NumberAnimation {
                    duration: 220
                    easing.type: pressed ? Easing.OutCubic : Easing.OutBack
                    easing.overshoot: 1.6
                }
            }
            Behavior on smoothVisualPos {
                enabled: !osdSlider.pressed
                NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
            }

            Layout.preferredWidth: Variables.volumeHeight
            Layout.alignment: Qt.AlignVCenter
            padding: 0
            implicitWidth: Variables.volumeHeight
            implicitHeight: Variables.scaled(28)
            hoverEnabled: true

            from: 0.0
            to: 1.0
            value: root.currentLevel

            onMoved: {
                BrightnessService.setBrightness(value)
                if (!root.isInteracting) {
                    osdTimer.restart()
                }
            }

            background: Item {
                x: osdSlider.leftPadding
                y: osdSlider.topPadding + osdSlider.availableHeight / 2 - height / 2
                implicitWidth: osdSlider.Layout.preferredWidth
                implicitHeight: osdSlider.pillTrackHeight
                width: osdSlider.availableWidth
                height: implicitHeight

                readonly property real handleLeft: osdSlider.smoothVisualPos * (width - osdSlider.pillHandleWidth)
                readonly property real activeRight: Math.max(0, handleLeft - osdSlider.pillTrackGap)
                readonly property real inactiveLeft: Math.min(width, handleLeft + osdSlider.pillHandleWidth + osdSlider.pillTrackGap)

                Rectangle {
                    id: activeTrack
                    anchors.left: parent.left
                    height: parent.height
                    width: parent.activeRight
                    visible: width > 1
                    topLeftRadius: height / 2
                    bottomLeftRadius: height / 2
                    topRightRadius: osdSlider.pillInnerCorner
                    bottomRightRadius: osdSlider.pillInnerCorner
                    color: Variables.iconColor

                    Behavior on color { ColorAnimation { duration: 160 } }
                }

                Rectangle {
                    id: inactiveTrack
                    x: parent.inactiveLeft
                    height: parent.height
                    width: Math.max(0, parent.width - parent.inactiveLeft)
                    visible: width > 1
                    topLeftRadius: osdSlider.pillInnerCorner
                    bottomLeftRadius: osdSlider.pillInnerCorner
                    topRightRadius: height / 2
                    bottomRightRadius: height / 2
                    color: Variables.backgroundColorUI

                    Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
                }
            }

            handle: Rectangle {
                x: osdSlider.leftPadding + osdSlider.smoothVisualPos * (osdSlider.availableWidth - width)
                y: osdSlider.topPadding + osdSlider.availableHeight / 2 - height / 2
                implicitWidth: osdSlider.pillHandleWidth
                implicitHeight: osdSlider.pillHandleHeight
                width: implicitWidth
                height: implicitHeight
                radius: width / 2
                color: osdSlider.pressed ? Qt.lighter(Variables.iconColor, 1.15) : Variables.iconColor

                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }

        Text {
            text: Math.round(root.currentLevel * 100) + "%"
            font.pixelSize: Variables.fontSize * 0.85
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            color: osdSlider.pressed ? Variables.iconColor : Variables.textColor
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: Variables.scaled(42)
            horizontalAlignment: Text.AlignRight

            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
}
