import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell
import "../"

Item {
    id: root

    property var daemon: null
    readonly property var notification: daemon ? daemon.currentPopup : Variables.currentNotif
    property bool expanded: false

    readonly property real iconSize: Math.max(Variables.fontSize * 2.4, Variables.height * 2)
    readonly property real contentWidth: {
        const hasIcon = notification !== null && notification !== undefined
        const columnWidth = Math.max(headerLayout.implicitWidth, bodyMetrics.advanceWidth)
        return columnWidth + Variables.circleWidth
            + (hasIcon ? iconSize : 0)
            + Variables.spacing * (hasIcon ? 4 : 3)
    }
    readonly property real contentHeight: notifLayout.implicitHeight + (Variables.spacing * 2) + progressBarTrack.height

    readonly property real minWidth: Variables.width * 4
    readonly property real collapsedMaxWidth: Variables.width * 8
    readonly property real maxWidth: Variables.width * 12
    readonly property real minHeight: Variables.height * 4
    readonly property real maxHeight: Variables.height * 8

    readonly property int urgencyLevel: {
        if (!notification || notification.urgency === undefined)
            return 1
        const value = Number(notification.urgency)
        return value >= 0 && value <= 2 ? value : 1
    }
    readonly property color urgencyColor: urgencyLevel === 2
        ? Variables.buttonColor
        : (urgencyLevel === 0 ? Variables.borderColor : Variables.iconColor)

    readonly property int hoverAnimDuration: Math.round(Variables.activeDurationUI * 0.5)

    implicitWidth: Math.min(Math.max(contentWidth, minWidth),
        expanded ? maxWidth : collapsedMaxWidth)
    implicitHeight: Math.min(Math.max(contentHeight, minHeight), maxHeight)
    Layout.fillWidth: expanded

    function appInitial() {
        const app = daemon && notification ? daemon.notificationApp(notification) : ""
        return app.length > 0 ? app.charAt(0).toUpperCase() : "?"
    }

    SequentialAnimation {
        id: popAnim

        running: false
        NumberAnimation {
            target: notifLayout
            property: "scale"
            from: 1.0
            to: 0.92
            duration: Math.round(Variables.fadeAnimation * 0.3)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: notifLayout
            property: "scale"
            from: 0.92
            to: 1.0
            duration: Math.round(Variables.activeDurationUI * 0.55)
            easing.type: Variables.activeAnimationUI
        }
    }

    Connections {
        target: Variables

        function onNotifWidgetChanged() {
            if (Variables.notifWidget) {
                Variables.expandedState = false
            }
        }
    }

    Connections {
        target: daemon || null
        enabled: daemon !== null
        ignoreUnknownSignals: true

        function onPopupAdded() {
            if (Variables.notifWidget && !root.expanded) {
                progressAnim.restart()
            }
            popAnim.restart()
        }

        function onNotificationClosed() {
            if (Variables.notifWidget && !root.expanded) {
                progressAnim.restart()
            }
        }
    }

    TextMetrics {
        id: bodyMetrics
        font.pixelSize: Variables.fontSize
        text: bodyText.text
    }

    RowLayout {
        id: notifLayout

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: progressBarTrack.top
        anchors.margins: Variables.spacing
        spacing: Variables.spacing
        transformOrigin: Item.Center
        opacity: !Variables.notifWidget ? 0.0 : 1.0

        Behavior on opacity {
            NumberAnimation { duration: Variables.fadeAnimation }
        }

        ClippingWrapperRectangle {
            readonly property real iconSize: Math.max(Variables.fontSize * 2.4, Variables.height * 2)
            readonly property bool hasImage: notification && daemon
                && daemon.notificationImage(notification) !== ""

            Layout.preferredWidth: iconSize
            Layout.preferredHeight: iconSize
            Layout.minimumWidth: iconSize
            Layout.minimumHeight: iconSize
            Layout.alignment: Qt.AlignVCenter
            radius: Variables.imgRadius
            color: Colors.color1
            visible: hasImage

            Image {
                anchors.fill: parent
                source: notification && daemon ? daemon.notificationImage(notification) : ""
                fillMode: Image.PreserveAspectCrop
                smooth: true
            }
        }

        Rectangle {
            readonly property real iconSize: Math.max(Variables.fontSize * 2.4, Variables.height * 2)
            readonly property bool hasImage: notification && daemon
                && daemon.notificationImage(notification) !== ""

            Layout.preferredWidth: iconSize
            Layout.preferredHeight: iconSize
            Layout.minimumWidth: iconSize
            Layout.minimumHeight: iconSize
            Layout.alignment: Qt.AlignVCenter
            radius: width / 2
            color: Variables.iconColor
            visible: notification && !hasImage

            Text {
                anchors.centerIn: parent
                color: Variables.uiColor
                font.pixelSize: Variables.fontSize * 1.2
                font.bold: true
                text: root.appInitial()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Variables.spacing / 2
            clip: true

            RowLayout {
                id: headerLayout
                Layout.fillWidth: true
                spacing: Variables.spacing * 0.4

                Text {
                    color: root.urgencyLevel === 2 ? root.urgencyColor : Variables.iconColor
                    elide: Text.ElideRight
                    font.pixelSize: Variables.fontSize * 0.78
                    font.bold: true
                    font.letterSpacing: Variables.fontSize * 0.04
                    text: notification && daemon ? daemon.notificationApp(notification).toUpperCase() : ""
                }

                Text {
                    color: Variables.textColor
                    opacity: 0.4
                    font.pixelSize: Variables.fontSize * 0.78
                    text: notification && daemon ? "·" : ""
                }

                Text {
                    Layout.fillWidth: true
                    color: Variables.textColor
                    elide: Text.ElideRight
                    font.bold: true
                    font.pixelSize: Variables.fontSize
                    text: notification && daemon ? daemon.notificationTitle(notification) : ""
                }

                Text {
                    color: Variables.textColor
                    opacity: 0.6
                    font.pixelSize: Variables.fontSize * 0.78
                    text: notification && daemon ? daemon.notificationTime(notification) : ""
                }
            }

            Text {
                id: bodyText
                Layout.fillWidth: true
                color: Variables.textColor
                textFormat: Text.PlainText
                elide: Text.ElideRight
                wrapMode: Text.Wrap
                maximumLineCount: root.expanded ? 3 : 2
                font.pixelSize: Variables.fontSize
                text: notification && daemon ? daemon.notificationBody(notification) : ""
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Variables.spacing / 2
                visible: root.expanded && notification && notification.actions && notification.actions.length > 0
                spacing: Variables.spacing / 2

                Repeater {
                    model: visible ? Math.min(notification.actions.length, 2) : 0

                    Rectangle {
                        id: actionButton

                        readonly property var action: notification.actions[index]

                        Layout.preferredHeight: Variables.circleHeight
                        Layout.fillWidth: true
                        radius: height / 2
                        color: actionMouse.containsMouse ? Variables.iconColor : Variables.buttonColor
                        border.color: actionMouse.containsMouse ? Variables.buttonColor : Variables.borderColor
                        border.width: Variables.borderWidth
                        scale: actionMouse.pressed ? 0.95 : 1.0

                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on border.color { ColorAnimation { duration: 140 } }
                        Behavior on scale {
                            NumberAnimation {
                                duration: 120
                                easing.type: Easing.OutCubic
                            }
                        }

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: Variables.notificationActionMargin
                            anchors.rightMargin: Variables.notificationActionMargin
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: actionMouse.containsMouse ? Variables.uiColor : Variables.textColor
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.pixelSize: Variables.fontSize / 1.3
                            text: actionButton.action ? actionButton.action.text : ""

                            Behavior on color { ColorAnimation { duration: 140 } }
                        }

                        MouseArea {
                            id: actionMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: daemon.invokeAction(actionButton.action, notification)
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: Variables.circleWidth
            Layout.preferredHeight: Variables.circleHeight
            Layout.minimumWidth: Variables.circleWidth
            Layout.minimumHeight: Variables.circleHeight
            Layout.alignment: Qt.AlignTop
            radius: width / 2
            color: closeMouse.containsMouse ? Variables.iconColor : Variables.backgroundColorUI
            border.color: closeMouse.containsMouse ? Variables.buttonColor : Variables.borderColor
            border.width: Variables.borderWidth
            scale: closeMouse.pressed ? 0.9 : (closeMouse.containsMouse ? 1.08 : 1.0)

            Behavior on color { ColorAnimation { duration: 140 } }
            Behavior on border.color { ColorAnimation { duration: 140 } }
            Behavior on scale {
                NumberAnimation {
                    duration: root.hoverAnimDuration
                    easing.type: Variables.activeAnimationUI
                }
            }

            Text {
                anchors.centerIn: parent
                color: closeMouse.containsMouse ? Variables.uiColor : Variables.textColor
                font.pixelSize: Variables.fontSize * 0.78
                font.bold: true
                text: "✕"

                Behavior on color { ColorAnimation { duration: 140 } }
            }

            MouseArea {
                id: closeMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: daemon.dismissNotification(notification)
            }
        }
    }

    Rectangle {
        id: progressBarTrack

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Variables.borderWidth
        color: "transparent"
        visible: Variables.notifWidget

        Rectangle {
            id: progressBarFill

            height: parent.height
            color: root.urgencyLevel === 2 ? root.urgencyColor : Variables.textColor
            radius: height / 2

            Behavior on color { ColorAnimation { duration: 140 } }
        }

        NumberAnimation {
            id: progressAnim

            target: progressBarFill
            property: "width"
            from: progressBarTrack.width
            to: 0
            duration: Variables.notifTimer
            running: Variables.notifWidget
            paused: root.expanded

            onFinished: {
                if (daemon && daemon.currentPopup) {
                    daemon.removePopup(daemon.currentPopup)
                    if (daemon.currentPopup && !root.expanded) {
                        progressAnim.restart()
                    }
                } else {
                    Variables.notifWidget = false
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        onEntered: root.expanded = true
        onExited: root.expanded = false
    }
}
