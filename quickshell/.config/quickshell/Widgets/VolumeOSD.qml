import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Services.Pipewire
import "../"

RowLayout {
    id: root

    property var audioNode: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    readonly property bool isMuted: Boolean(audioNode && audioNode.muted)
    readonly property real currentVolume: audioNode ? Math.max(0.0, Math.min(1.0, audioNode.volume)) : 0.0
    readonly property string volumeIcon: {
        if (isMuted || currentVolume <= 0.001) return "󰖁";
        if (currentVolume < 0.34) return "󰕿";
        if (currentVolume < 0.67) return "󰖀";
        return "󰕾";
    }
    readonly property bool isInteracting: osdHover.hovered || osdSlider.pressed || iconMouse.containsMouse

    onIsInteractingChanged: {
        if (isInteracting) {
            osdTimer.stop();
        } else if (Variables.volumeOSD) {
            osdTimer.restart();
        }
    }

    implicitWidth: osdContent.implicitWidth
    implicitHeight: osdContent.implicitHeight

    Layout.preferredWidth: visible ? implicitWidth : 0
    Layout.preferredHeight: visible ? implicitHeight : 0

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink ]
    }

    function cancelOsd() {
        osdTimer.stop();
        Variables.volumeOSD = false;
    }

    Timer {
        id: startupDelay
        interval: 1000
        running: true
    }

    Connections {
        target: root.audioNode
        ignoreUnknownSignals: true

        function onVolumeChanged() { root.triggerOsd() }
        function onMutedChanged() { root.triggerOsd() }
    }

    Connections {
        target: Variables
        function onVolumeOSDChanged() {
            if (!Variables.volumeOSD) {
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
            Variables.volumeOSD = false;
            Variables.expandedState = Variables.osdPreExpanded;
            Variables.osdPreExpanded = false;
        }
    }

    function triggerOsd() {
        if (startupDelay.running || Variables.lockScreen || Variables.powerMenu) return;

        if (!Variables.volumeOSD && !Variables.brightnessOSD) {
            Variables.osdPreExpanded = Variables.expandedState;
        }

        Variables.brightnessOSD = false;
        Variables.expandedState = false;
        Variables.volumeOSD = true;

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
                if (!root.audioNode) return;
                let step = (event.modifiers & Qt.ShiftModifier) ? 0.01 : 0.02;
                let delta = event.angleDelta.y > 0 ? step : -step;
                root.audioNode.volume = Math.max(osdSlider.from, Math.min(osdSlider.to, root.audioNode.volume + delta));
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

            radius: root.isMuted ? Variables.scaled(10) : width / 2
            color: root.isMuted
                ? (iconMouse.containsMouse ? Qt.alpha(Variables.iconColor, 0.22) : Variables.backgroundColorUI)
                : Qt.alpha(Variables.iconColor, iconMouse.containsMouse ? 0.32 : 0.2)
            border.width: root.isMuted ? Variables.borderWidth : 0
            border.color: iconMouse.containsMouse ? Variables.iconColor : Variables.borderColor
            scale: iconMouse.pressed ? 0.88 : 1.0

            Behavior on radius {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.4
                }
            }
            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on border.color { ColorAnimation { duration: 160 } }
            Behavior on scale {
                NumberAnimation {
                    duration: iconMouse.pressed ? 90 : 240
                    easing.type: iconMouse.pressed ? Easing.OutCubic : Easing.OutBack
                    easing.overshoot: 1.6
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.volumeIcon
                font.pixelSize: Variables.fontSize * 0.95
                color: root.isMuted
                    ? (iconMouse.containsMouse ? Variables.iconColor : Qt.alpha(Variables.textColor, 0.75))
                    : Variables.iconColor

                Behavior on color { ColorAnimation { duration: 160 } }
            }

            MouseArea {
                id: iconMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.audioNode) {
                        root.audioNode.muted = !root.audioNode.muted;
                    }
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
            value: root.currentVolume

            onMoved: {
                if (root.audioNode) {
                    root.audioNode.volume = value
                }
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
                    color: root.isMuted ? Qt.alpha(Variables.textColor, 0.3) : Variables.iconColor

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
                color: root.isMuted
                    ? Qt.alpha(Variables.textColor, 0.75)
                    : (osdSlider.pressed ? Qt.lighter(Variables.iconColor, 1.15) : Variables.iconColor)

                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }

        Text {
            text: root.isMuted ? "0%" : Math.round(root.currentVolume * 100) + "%"
            font.pixelSize: Variables.fontSize * 0.85
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            color: osdSlider.pressed
                ? Variables.iconColor
                : (root.isMuted ? Qt.alpha(Variables.textColor, 0.55) : Variables.textColor)
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: Variables.scaled(42)
            horizontalAlignment: Text.AlignRight

            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
}
