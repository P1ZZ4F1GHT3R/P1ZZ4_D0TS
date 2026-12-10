import QtQuick
import QtQuick.Layouts
import "../Services"
import "../"

Rectangle {
    id: card

    implicitWidth: Variables.userWidth
    implicitHeight: cardLayout.implicitHeight + Variables.spacing * 1.6

    color: Variables.backgroundColorUI
    radius: Variables.radius
    border.color: cardMouse.containsMouse ? Variables.iconColor : Variables.borderColor
    border.width: Variables.borderWidth
    scale: cardMouse.pressed ? 0.98 : 1.0

    readonly property int deltaSeconds: ScreenTimeService.liveTotalSeconds - ScreenTimeService.liveYesterdaySeconds
    readonly property bool hasYesterday: ScreenTimeService.liveYesterdaySeconds > 0
    readonly property bool overLimit: ScreenTimeService.overallLimitSeconds > 0
        && ScreenTimeService.liveTotalSeconds >= ScreenTimeService.overallLimitSeconds

    Behavior on border.color { ColorAnimation { duration: 140 } }
    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    MouseArea {
        id: cardMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Variables.openScreenTime()
    }

    ColumnLayout {
        id: cardLayout
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: Variables.spacing * 1.1
            rightMargin: Variables.spacing * 1.1
        }
        spacing: Variables.spacing * 0.55

        RowLayout {
            Layout.fillWidth: true
            spacing: Variables.spacing * 0.65

            Rectangle {
                Layout.preferredWidth: Variables.circleWidth * 1.35
                Layout.preferredHeight: Variables.circleHeight * 1.35
                radius: width / 2
                color: cardMouse.containsMouse ? Variables.iconColor : Variables.uiColor
                border.color: Variables.borderColor
                border.width: 1

                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    anchors.centerIn: parent
                    text: "󰔟"
                    font.pixelSize: Variables.fontSize
                    color: cardMouse.containsMouse ? Variables.uiColor : Variables.iconColor

                    Behavior on color { ColorAnimation { duration: 140 } }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Variables.spacing * 0.4

                    Text {
                        text: "Screen Time"
                        color: Variables.textColor
                        font.pixelSize: Variables.fontSize * 0.88
                        font.weight: Font.DemiBold
                    }

                    Text {
                        visible: ScreenTimeService.liveCurrentApp !== "" && ScreenTimeService.liveCurrentApp !== "Desktop" && ScreenTimeService.liveCurrentApp !== "Quickshell"
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: "· " + ScreenTimeService.liveCurrentApp
                        color: Variables.textColor
                        opacity: 0.6
                        font.pixelSize: Variables.fontSize * 0.72
                    }
                }

                Text {
                    text: {
                        if (!Variables.screenTimeEnabled) return "Tracking paused";
                        if (ScreenTimeService.overallLimitSeconds > 0) {
                            return card.overLimit
                                ? ("Limit reached (" + ScreenTimeService.formatTime(ScreenTimeService.overallLimitSeconds) + ")")
                                : (ScreenTimeService.formatTime(ScreenTimeService.overallLimitSeconds - ScreenTimeService.liveTotalSeconds) + " left today");
                        }
                        if (!card.hasYesterday) {
                            return ScreenTimeService.liveAverageSeconds > 0
                                ? ("Avg " + ScreenTimeService.formatTime(ScreenTimeService.liveAverageSeconds) + "/day")
                                : "Tracking active window";
                        }
                        const prefix = card.deltaSeconds >= 0 ? "↑ " : "↓ ";
                        return prefix + ScreenTimeService.formatTime(Math.abs(card.deltaSeconds)) + " vs yesterday";
                    }
                    color: card.overLimit ? Variables.buttonColor : Variables.textColor
                    opacity: card.overLimit ? 0.95 : 0.68
                    font.pixelSize: Variables.fontSize * 0.72
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            Text {
                text: ScreenTimeService.formatTime(ScreenTimeService.liveTotalSeconds)
                color: Variables.textColor
                font.pixelSize: Variables.fontSize * 1.15
                font.bold: true
                font.features: ({ "tnum": 1 })
            }

            Text {
                text: "󰅂"
                color: cardMouse.containsMouse ? Variables.iconColor : Variables.textColor
                opacity: cardMouse.containsMouse ? 1.0 : 0.55
                font.pixelSize: Variables.fontSize

                Behavior on color { ColorAnimation { duration: 140 } }
                Behavior on opacity { NumberAnimation { duration: 140 } }
            }
        }

        // Progress bar (against daily limit if set, otherwise against daily average)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Variables.scaled(6)
            radius: height / 2
            color: Variables.uiColor
            border.color: Variables.borderColor
            border.width: 1
            clip: true

            Rectangle {
                height: parent.height
                width: Math.max(parent.height, parent.width * ScreenTimeService.liveClampedProgress)
                visible: ScreenTimeService.liveTotalSeconds > 0
                radius: parent.radius
                color: card.overLimit ? Variables.buttonColor : Variables.iconColor

                Behavior on width {
                    NumberAnimation {
                        duration: Variables.fadeAnimation
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        // Top 3 apps mini chips
        RowLayout {
            Layout.fillWidth: true
            spacing: Variables.spacing * 0.45
            visible: ScreenTimeService.liveTopApps.length > 0

            Repeater {
                model: ScreenTimeService.liveTopApps.slice(0, 3)

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: Variables.scaled(26)
                    radius: height / 2
                    color: Variables.uiColor
                    border.color: Variables.borderColor
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Variables.scaled(8)
                        anchors.rightMargin: Variables.scaled(8)
                        spacing: Variables.scaled(5)

                        Image {
                            id: miniIcon
                            Layout.preferredWidth: Variables.scaled(14)
                            Layout.preferredHeight: Variables.scaled(14)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            source: ScreenTimeService.iconSource(modelData.icon)
                            visible: source !== "" && status === Image.Ready
                        }

                        Text {
                            visible: !miniIcon.visible
                            text: modelData.name ? modelData.name.charAt(0).toUpperCase() : "?"
                            color: Variables.iconColor
                            font.pixelSize: Variables.fontSize * 0.65
                            font.bold: true
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: modelData.name || modelData.class
                            color: Variables.textColor
                            font.pixelSize: Variables.fontSize * 0.68
                        }

                        Text {
                            text: ScreenTimeService.formatTime(modelData.seconds)
                            color: Variables.iconColor
                            font.pixelSize: Variables.fontSize * 0.68
                            font.weight: Font.DemiBold
                            font.features: ({ "tnum": 1 })
                        }
                    }
                }
            }
        }
    }
}
