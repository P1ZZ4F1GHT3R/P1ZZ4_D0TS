import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import "../"

Rectangle {
    id: root

    Layout.preferredWidth: Variables.volumeWidth
    Layout.preferredHeight: Variables.volumeHeight
    radius: Variables.radius
    color: Variables.backgroundColorUI
    border.color: Variables.borderColor
    border.width: Variables.borderWidth

    property var audioNode: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    readonly property bool isMuted: Boolean(audioNode && audioNode.muted)
    readonly property real currentVolume: audioNode ? Math.max(0.0, Math.min(1.0, audioNode.volume)) : 0.0
    readonly property string volumeIcon: {
        if (isMuted || currentVolume <= 0.001) return "󰖁";
        if (currentVolume < 0.34) return "󰕿";
        if (currentVolume < 0.67) return "󰖀";
        return "󰕾";
    }

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink ]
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
            text: root.isMuted ? "0%" : Math.round(root.currentVolume * 100) + "%"
            font.pixelSize: Variables.fontSize * 0.65
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            color: volSlider.pressed
                ? Variables.iconColor
                : (root.isMuted ? Qt.alpha(Variables.textColor, 0.55) : Variables.textColor)
            scale: volSlider.pressed ? 1.08 : 1.0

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
            id: volSlider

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
                enabled: !volSlider.pressed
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

            value: root.currentVolume

            onMoved: {
                if (root.audioNode) {
                    root.audioNode.volume = value
                }
            }

            background: Item {
                x: volSlider.leftPadding + volSlider.availableWidth / 2 - width / 2
                y: volSlider.topPadding
                implicitWidth: volSlider.pillTrackWidth
                implicitHeight: Variables.sliderTrackHeight
                width: implicitWidth
                height: volSlider.availableHeight

                readonly property real handleTop: volSlider.smoothVisualPos * (height - volSlider.pillHandleThickness)
                readonly property real inactiveBottom: Math.max(0, handleTop - volSlider.pillTrackGap)
                readonly property real activeTop: Math.min(height, handleTop + volSlider.pillHandleThickness + volSlider.pillTrackGap)

                Rectangle {
                    id: inactiveTrack
                    anchors.top: parent.top
                    width: parent.width
                    height: parent.inactiveBottom
                    visible: height > 1
                    topLeftRadius: width / 2
                    topRightRadius: width / 2
                    bottomLeftRadius: volSlider.pillInnerCorner
                    bottomRightRadius: volSlider.pillInnerCorner
                    color: Variables.uiColor

                    Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
                }

                Rectangle {
                    id: activeTrack
                    y: parent.activeTop
                    width: parent.width
                    height: Math.max(0, parent.height - parent.activeTop)
                    visible: height > 1
                    topLeftRadius: volSlider.pillInnerCorner
                    topRightRadius: volSlider.pillInnerCorner
                    bottomLeftRadius: width / 2
                    bottomRightRadius: width / 2
                    color: root.isMuted ? Qt.alpha(Variables.textColor, 0.28) : Variables.iconColor

                    Behavior on color { ColorAnimation { duration: 160 } }
                }
            }

            handle: Rectangle {
                x: volSlider.leftPadding + volSlider.availableWidth / 2 - width / 2
                y: volSlider.topPadding + volSlider.smoothVisualPos * (volSlider.availableHeight - height)
                implicitWidth: volSlider.pillHandleLength
                implicitHeight: volSlider.pillHandleThickness
                width: implicitWidth
                height: implicitHeight
                radius: height / 2
                color: root.isMuted
                    ? Qt.alpha(Variables.textColor, 0.75)
                    : (volSlider.pressed ? Qt.lighter(Variables.iconColor, 1.15) : Variables.iconColor)

                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }

        Rectangle {
            id: muteButton

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Variables.scaled(40)
            Layout.preferredHeight: Variables.scaled(40)

            radius: root.isMuted ? Variables.scaled(12) : width / 2
            color: root.isMuted
                ? (muteMouse.containsMouse ? Qt.alpha(Variables.iconColor, 0.22) : Variables.uiColor)
                : (muteMouse.containsMouse ? Qt.lighter(Variables.iconColor, 1.08) : Variables.iconColor)
            border.width: root.isMuted ? Variables.borderWidth : 0
            border.color: muteMouse.containsMouse ? Variables.iconColor : Variables.borderColor
            scale: muteMouse.pressed ? 0.86 : 1.0

            Behavior on radius {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.4
                }
            }
            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }
            Behavior on scale {
                NumberAnimation {
                    duration: muteMouse.pressed ? 90 : 280
                    easing.type: muteMouse.pressed ? Easing.OutCubic : Easing.OutBack
                    easing.overshoot: 1.7
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.volumeIcon
                font.pixelSize: Variables.fontSize
                color: root.isMuted
                    ? (muteMouse.containsMouse ? Variables.iconColor : Variables.textColor)
                    : Variables.uiColor

                Behavior on color { ColorAnimation { duration: 150 } }
            }

            MouseArea {
                id: muteMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.audioNode) {
                        root.audioNode.muted = !root.audioNode.muted
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: (mouse) => mouse.accepted = false
        onWheel: (wheel) => {
            if (!root.audioNode) return;
            let step = 0.02;
            let delta = wheel.angleDelta.y > 0 ? step : -step;
            root.audioNode.volume = Math.max(volSlider.from, Math.min(volSlider.to, root.audioNode.volume + delta));
        }
    }
}
