import QtQuick
import "../Common"
import "../"

FocusScope {
    id: popupRoot

    implicitWidth: view.desiredWidth
    implicitHeight: view.desiredHeight

    focus: true
    Component.onCompleted: view.forceActiveFocus()

    ScreenTimeView {
        id: view
        anchors.fill: parent
        embedded: false
        focus: true
        onCloseRequested: Variables.closeScreenTime()
    }
}
