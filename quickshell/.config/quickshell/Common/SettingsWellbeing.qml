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

    // ScreenTimeView is heavy (charts, lists, app icons): only keep it
    // instantiated while the wellbeing page is actually on screen, including
    // the fade-out window so the exit animation still shows live content.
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
