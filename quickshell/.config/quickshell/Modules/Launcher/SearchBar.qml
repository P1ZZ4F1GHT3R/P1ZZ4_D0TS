import QtQuick
import "../../Common"
import "../../"

AnimatedInput {
    id: root

    property bool needsInitialFocus: false
    property bool inputActive: true
    property bool gridMode: false

    signal escapePressed()
    signal returnPressed()
    signal upPressed()
    signal downPressed()
    signal leftPressed()
    signal rightPressed()
    signal backspaceEmptyPressed()

    onHasFocusChanged: {
        if (hasFocus) {
            root.needsInitialFocus = false;
        }
    }

    Timer {
        interval: 50
        running: Variables.launcherOpen && root.inputActive && root.needsInitialFocus && !root.hasFocus
        repeat: true
        onTriggered: root.forceInputFocus()
    }

    inputItem.Keys.onEscapePressed: root.escapePressed()
    inputItem.Keys.onReturnPressed: root.returnPressed()
    inputItem.Keys.onUpPressed: root.upPressed()
    inputItem.Keys.onDownPressed: root.downPressed()

    inputItem.Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Backspace && root.text.length === 0) {
            root.backspaceEmptyPressed();
        } else if (root.gridMode) {
            if (event.key === Qt.Key_Left) { root.leftPressed(); event.accepted = true; }
            else if (event.key === Qt.Key_Right) { root.rightPressed(); event.accepted = true; }
        }
    }
}
