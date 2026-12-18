import QtQuick
import "../Services"
import "../"

FocusScope {
    id: wellbeingRoot

    implicitWidth: parent ? parent.width : Variables.settingsContentMaxWidth
    implicitHeight: parent ? parent.height : Variables.scaled(560)

    onVisibleChanged: {
        if (visible) {
            ScreenTimeService.todayIso = ScreenTimeService.isoDate(new Date());
            ScreenTimeService.refreshStats();
        }
    }

    Loader {
        id: viewLoader
        anchors.fill: parent
        active: wellbeingRoot.visible || wellbeingRoot.opacity > 0.01

        sourceComponent: ScreenTimeView {
            id: view
            anchors.fill: parent
            embedded: true
            focus: true
        }
    }
}
