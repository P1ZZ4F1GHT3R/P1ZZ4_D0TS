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

    readonly property real collapsedWidth: Variables.width * 8
    readonly property real expandedWidth: Variables.width * 12
    readonly property real contentHeight: notifLayout.implicitHeight + (Variables.spacing * 2) + progressBarTrack.height

    implicitWidth: expanded ? expandedWidth : collapsedWidth
    implicitHeight: expanded
        ? Math.max(Variables.height * 5, contentHeight)
        : Math.max(Variables.height * 4, contentHeight)
    Layout.fillWidth: expanded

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
        }

        function onNotificationClosed() {
            if (Variables.notifWidget && !root.expanded) {
                progressAnim.restart()
            }
        }
    }

    RowLayout {
        id: notifLayout

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: progressBarTrack.top
        anchors.margins: Variables.spacing
        spacing: Variables.spacing
        opacity: !Variables.notifWidget ? 0.0 : 1.0

        Behavior on opacity {
            NumberAnimation { duration: Variables.fadeAnimation }
        }

        ClippingWrapperRectangle {
            readonly property real iconSize: Math.max(Variables.fontSize * 2.4, Variables.height * 2)

            Layout.preferredWidth: iconSize
            Layout.preferredHeight: iconSize
            Layout.minimumWidth: iconSize
            Layout.minimumHeight: iconSize
            Layout.alignment: Qt.AlignVCenter
            radius: Variables.imgRadius
            color: Colors.color1
            visible: notification && daemon && daemon.notificationImage(notification) !== ""

            Image {
                anchors.fill: parent
                source: notification && daemon ? daemon.notificationImage(notification) : ""
                fillMode: Image.PreserveAspectCrop
                smooth: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Variables.spacing / 2
            clip: true

            Text {
                Layout.fillWidth: true
                color: Variables.textColor
                elide: Text.ElideRight
                font.bold: true
                font.pixelSize: Variables.fontSize
                text: notification && daemon
                    ? daemon.notificationApp(notification) + " - " + daemon.notificationTitle(notification)
                    : ""
            }

            Text {
                Layout.fillWidth: true
                color: Variables.textColor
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

                        Layout.preferredHeight: Math.max(Variables.height * 1.4, Variables.fontSize * 1.6)
                        Layout.fillWidth: true
                        radius: Variables.barRadius
                        color: Variables.buttonColor
                        opacity: actionMouse.containsMouse ? 0.85 : 1

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: Variables.notificationActionMargin
                            anchors.rightMargin: Variables.notificationActionMargin
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: Variables.textColor
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.pixelSize: Variables.fontSize / 1.3
                            text: actionButton.action ? actionButton.action.text : ""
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
            radius: Variables.circleRadius
            color: Variables.buttonColor
            opacity: closeMouse.containsMouse ? 0.85 : 1
            visible: root.expanded

            Text {
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Variables.textColor
                font.pixelSize: Variables.fontSize * 0.85
                font.bold: true
                text: "X"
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
            color: Variables.textColor
            radius: height / 2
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