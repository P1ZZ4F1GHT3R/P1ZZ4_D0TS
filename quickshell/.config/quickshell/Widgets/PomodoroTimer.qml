import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../"

Rectangle {
    id: pomodoroWidget

    implicitWidth: Variables.pomodoroWidth
    implicitHeight: Variables.pomodoroHeight

    color: Variables.backgroundColorUI
    radius: Variables.radius
    border.color: Variables.borderColor
    border.width: Variables.borderWidth

    property string activeMode: "pomodoro"

    property int timerDuration: 0
    property int timerTimeLeft: 0
    property bool timerIsRunning: false

    property real stopwatchStartTime: 0
    property int stopwatchAccumulatedMs: 0
    property int stopwatchElapsedMs: 0
    property bool stopwatchIsRunning: false
    property int stopwatchLapCount: 0
    property string stopwatchLastLap: ""

    readonly property var modes: [
        { id: "pomodoro", icon: "󰔛" },
        { id: "timer", icon: "󰀠" },
        { id: "stopwatch", icon: "󰔚" }
    ]

    readonly property int activeModeIndex: {
        for (let i = 0; i < modes.length; i++) {
            if (modes[i].id === activeMode)
                return i;
        }
        return 0;
    }

    readonly property bool isCurrentRunning: {
        if (activeMode === "pomodoro") return Variables.pomodoroIsRunning;
        if (activeMode === "timer") return timerIsRunning;
        return stopwatchIsRunning;
    }

    readonly property bool isTimerSetup: activeMode === "timer" && !timerIsRunning

    readonly property bool canStartCurrent: {
        if (activeMode === "timer" && !timerIsRunning) {
            return timerTimeLeft > 0 || timerDuration > 0;
        }
        return true;
    }

    readonly property int displayedSeconds: {
        if (activeMode === "pomodoro") return Variables.pomodoroTimeLeft;
        if (activeMode === "timer") return timerTimeLeft;
        return Math.floor(stopwatchElapsedMs / 1000);
    }

    readonly property var timeParts: {
        const total = Math.max(0, Math.floor(displayedSeconds));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const s = total % 60;
        const hStr = (h < 10 ? "0" : "") + h;
        const mStr = (m < 10 ? "0" : "") + m;
        const sStr = (s < 10 ? "0" : "") + s;
        return {
            hours: h,
            minutes: m,
            seconds: s,
            h1: hStr[0],
            h2: hStr[1],
            m1: mStr[0],
            m2: mStr[1],
            s1: sStr[0],
            s2: sStr[1]
        };
    }

    readonly property bool showHours: isTimerSetup || timeParts.hours > 0
    readonly property bool showMinutes: activeMode !== "timer" || isTimerSetup || timeParts.hours > 0 || timeParts.minutes > 0

    readonly property string msString: {
        const ms = Math.max(0, Math.floor(stopwatchElapsedMs)) % 1000;
        return ("00" + ms).slice(-3);
    }

    readonly property string statusLabel: {
        if (activeMode === "pomodoro") {
            return Variables.pomodoroIsBreak ? "Break" : "Focus";
        }
        if (activeMode === "timer") {
            if (timerIsRunning) return "Running";
            if (timerTimeLeft === 0 && timerDuration > 0) return "Done";
            return "Scroll to adjust";
        }
        if (stopwatchLapCount > 0) {
            return "Lap " + stopwatchLapCount + " · " + stopwatchLastLap;
        }
        return stopwatchIsRunning ? "Running" : (stopwatchElapsedMs > 0 ? "Paused" : "Stopwatch");
    }

    function adjustTimerUnit(unit, delta) {
        if (!isTimerSetup) return;
        const base = timerTimeLeft;
        let h = Math.floor(base / 3600);
        let m = Math.floor((base % 3600) / 60);
        let s = base % 60;

        if (unit === "hours") {
            h = ((h + delta) % 24 + 24) % 24;
        } else if (unit === "minutes") {
            m = ((m + delta) % 60 + 60) % 60;
        } else if (unit === "seconds") {
            s = ((s + delta) % 60 + 60) % 60;
        }

        const total = (h * 3600) + (m * 60) + s;
        timerDuration = total;
        timerTimeLeft = total;
    }

    function formatStopwatch(totalMs) {
        const clamped = Math.max(0, Math.floor(totalMs));
        const ms = clamped % 1000;
        const totalSeconds = Math.floor(clamped / 1000);
        const h = Math.floor(totalSeconds / 3600);
        const m = Math.floor((totalSeconds % 3600) / 60);
        const s = totalSeconds % 60;
        const msStr = ("00" + ms).slice(-3);

        if (h > 0) {
            return h + ":" + (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s + "." + msStr;
        }
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s + "." + msStr;
    }

    function sendNotification(appName, title, body) {
        timerNotification.command = [
            "notify-send",
            "--app-name=" + appName,
            "--icon=preferences-system-time",
            title,
            body
        ];
        timerNotification.running = true;
    }

    function updateFocusState() {
        if (Variables.pomodoroIsRunning && !Variables.pomodoroIsBreak) {
            Variables.workspacesHidden = true;
            Variables.systemHidden = true;
            Variables.pomodoroClock = true;
        } else {
            Variables.workspacesHidden = Variables.settingsOpen || Variables.focusMode;
            Variables.systemHidden = Variables.settingsOpen || Variables.focusMode;
            Variables.pomodoroClock = false;
        }
    }

    function togglePlayPause() {
        if (activeMode === "pomodoro") {
            Variables.pomodoroIsRunning = !Variables.pomodoroIsRunning;
        } else if (activeMode === "timer") {
            if (!timerIsRunning) {
                if (timerTimeLeft <= 0) {
                    if (timerDuration <= 0) return;
                    timerTimeLeft = timerDuration;
                }
                timerIsRunning = true;
            } else {
                timerIsRunning = false;
            }
        } else {
            if (stopwatchIsRunning) {
                stopwatchAccumulatedMs += (Date.now() - stopwatchStartTime);
                stopwatchElapsedMs = stopwatchAccumulatedMs;
                stopwatchIsRunning = false;
            } else {
                stopwatchStartTime = Date.now();
                stopwatchIsRunning = true;
            }
        }
    }

    function handleSecondaryAction() {
        if (activeMode === "pomodoro") {
            resetSpinAnim.restart();
            Variables.pomodoroIsRunning = false;
            Variables.pomodoroIsBreak = false;
            Variables.pomodoroTimeLeft = Variables.pomodoroTime;
        } else if (activeMode === "timer") {
            resetSpinAnim.restart();
            if (timerIsRunning) {
                timerIsRunning = false;
                timerTimeLeft = timerDuration;
            } else if (timerTimeLeft !== timerDuration) {
                timerTimeLeft = timerDuration;
            } else {
                timerDuration = 0;
                timerTimeLeft = 0;
            }
        } else {
            if (stopwatchIsRunning) {
                lapBounceAnim.restart();
                const nowMs = stopwatchAccumulatedMs + (Date.now() - stopwatchStartTime);
                stopwatchElapsedMs = nowMs;
                stopwatchLapCount += 1;
                stopwatchLastLap = formatStopwatch(nowMs);
            } else {
                resetSpinAnim.restart();
                stopwatchAccumulatedMs = 0;
                stopwatchElapsedMs = 0;
                stopwatchLapCount = 0;
                stopwatchLastLap = "";
            }
        }
    }

    function isModeRunning(modeId) {
        if (modeId === "pomodoro") return Variables.pomodoroIsRunning;
        if (modeId === "timer") return timerIsRunning;
        return stopwatchIsRunning;
    }

    Connections {
        target: Variables
        function onPomodoroIsRunningChanged() { pomodoroWidget.updateFocusState(); }
        function onPomodoroIsBreakChanged() { pomodoroWidget.updateFocusState(); }
    }

    Process {
        id: timerNotification
        command: []
    }

    Timer {
        id: pomodoroCountdown
        interval: 1000
        running: Variables.pomodoroIsRunning
        repeat: true
        onTriggered: {
            if (Variables.pomodoroTimeLeft > 0) {
                Variables.pomodoroTimeLeft -= 1;
            } else {
                Variables.pomodoroIsBreak = !Variables.pomodoroIsBreak;

                if (Variables.pomodoroIsBreak) {
                    Variables.pomodoroTimeLeft = Variables.breakTime;
                    pomodoroWidget.sendNotification("Pomodoro Timer", "Timer Complete", "Time is up! Take a break.");
                } else {
                    Variables.pomodoroTimeLeft = Variables.pomodoroTime;
                    pomodoroWidget.sendNotification("Pomodoro Timer", "Break Complete", "Break is over! Time to focus.");
                }
            }
        }
    }

    Timer {
        id: regularCountdown
        interval: 1000
        running: pomodoroWidget.timerIsRunning
        repeat: true
        onTriggered: {
            if (pomodoroWidget.timerTimeLeft > 1) {
                pomodoroWidget.timerTimeLeft -= 1;
            } else {
                pomodoroWidget.timerTimeLeft = 0;
                pomodoroWidget.timerIsRunning = false;
                pomodoroWidget.sendNotification("Timer", "Timer Complete", "Your countdown timer has finished.");
            }
        }
    }

    Timer {
        id: stopwatchTimer
        interval: 33
        running: pomodoroWidget.stopwatchIsRunning
        repeat: true
        onTriggered: {
            pomodoroWidget.stopwatchElapsedMs = pomodoroWidget.stopwatchAccumulatedMs + (Date.now() - pomodoroWidget.stopwatchStartTime);
        }
    }

    ColumnLayout {
        anchors {
            fill: parent
            margins: Variables.spacing
        }
        spacing: Variables.spacing * 0.4

        Rectangle {
            id: modeBar
            Layout.fillWidth: true
            Layout.preferredHeight: Variables.circleHeight * 1.3
            radius: height / 2
            color: Variables.uiColor
            border.color: Variables.borderColor
            border.width: Variables.borderWidth

            readonly property real innerInset: Variables.borderWidth + 2
            readonly property real segmentWidth: (width - innerInset * 2) / pomodoroWidget.modes.length

            Rectangle {
                id: activeTabPill
                y: modeBar.innerInset
                x: modeBar.innerInset + (pomodoroWidget.activeModeIndex * modeBar.segmentWidth)
                width: modeBar.segmentWidth
                height: modeBar.height - (modeBar.innerInset * 2)
                radius: height / 2
                color: Variables.iconColor

                Behavior on x {
                    NumberAnimation {
                        duration: Variables.activeDurationUI * 0.55
                        easing.type: Variables.activeAnimationUI
                    }
                }
            }

            Row {
                anchors.fill: parent
                anchors.margins: modeBar.innerInset

                Repeater {
                    model: pomodoroWidget.modes

                    delegate: Item {
                        required property var modelData
                        required property int index

                        readonly property bool selected: pomodoroWidget.activeMode === modelData.id
                        readonly property bool runningInBg: !selected && pomodoroWidget.isModeRunning(modelData.id)

                        width: modeBar.segmentWidth
                        height: parent.height

                        Row {
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text: modelData.icon
                                font.pixelSize: Variables.fontSize * 1.05
                                color: selected
                                    ? Variables.uiColor
                                    : (tabMouse.containsMouse ? Variables.iconColor : Variables.textColor)

                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            Rectangle {
                                width: 5
                                height: 5
                                radius: width / 2
                                anchors.verticalCenter: parent.verticalCenter
                                color: Variables.iconColor
                                visible: runningInBg
                            }
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pomodoroWidget.activeMode = modelData.id
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: pomodoroWidget.statusLabel
            color: Variables.textColor
            font.pixelSize: Variables.fontSize * 0.88
            opacity: 0.75
        }

        Column {
            id: clockDisplayContainer
            Layout.fillWidth: true
            spacing: Variables.spacing * 0.15

            readonly property real digitSize: pomodoroWidget.showHours
                ? Variables.fontSize * 1.72
                : Variables.fontSize * 2.5

            Text {
                id: digitMetrics
                text: "0"
                font.pixelSize: clockDisplayContainer.digitSize
                font.bold: true
                font.features: ({ "tnum": 1 })
                visible: false
            }

            Text {
                id: colonMetrics
                text: ":"
                font.pixelSize: clockDisplayContainer.digitSize * 0.9
                font.bold: true
                visible: false
            }

            Item {
                width: parent.width
                height: odometerRow.implicitHeight

                Row {
                    id: odometerRow
                    anchors.centerIn: parent
                    spacing: 0

                    Repeater {
                        model: [
                            { unit: "hours", suffix: "h", hasTrailingColon: true },
                            { unit: "minutes", suffix: "m", hasTrailingColon: true },
                            { unit: "seconds", suffix: "s", hasTrailingColon: false }
                        ]

                        delegate: Item {
                            id: unitGroup
                            required property var modelData
                            required property int index

                            readonly property bool isUnitVisible: {
                                if (modelData.unit === "hours") return pomodoroWidget.showHours;
                                if (modelData.unit === "minutes") return pomodoroWidget.showMinutes;
                                return true;
                            }

                            readonly property string d1Char: {
                                if (modelData.unit === "hours") return pomodoroWidget.timeParts.h1;
                                if (modelData.unit === "minutes") return pomodoroWidget.timeParts.m1;
                                return pomodoroWidget.timeParts.s1;
                            }

                            readonly property string d2Char: {
                                if (modelData.unit === "hours") return pomodoroWidget.timeParts.h2;
                                if (modelData.unit === "minutes") return pomodoroWidget.timeParts.m2;
                                return pomodoroWidget.timeParts.s2;
                            }

                            readonly property real pillPadX: pomodoroWidget.isTimerSetup ? 4 : 1
                            readonly property real targetWidth: isUnitVisible
                                ? ((digitMetrics.implicitWidth * 2) + (pillPadX * 2) + (modelData.hasTrailingColon ? colonMetrics.implicitWidth + 2 : 0))
                                : 0

                            width: targetWidth
                            height: digitMetrics.implicitHeight + (pomodoroWidget.isTimerSetup ? 12 : 4)
                            opacity: isUnitVisible ? 1.0 : 0.0
                            clip: true

                            Behavior on width {
                                NumberAnimation {
                                    duration: Variables.activeDurationUI * 0.45
                                    easing.type: Easing.OutCubic
                                }
                            }

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Variables.fadeAnimation * 0.8
                                    easing.type: Easing.OutCubic
                                }
                            }

                            Rectangle {
                                id: unitPill
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: (digitMetrics.implicitWidth * 2) + (unitGroup.pillPadX * 2)
                                height: parent.height
                                radius: Variables.radius * 0.75
                                color: (pomodoroWidget.isTimerSetup && unitMouse.containsMouse)
                                    ? Variables.uiColor
                                    : "transparent"
                                border.color: (pomodoroWidget.isTimerSetup && unitMouse.containsMouse)
                                    ? Variables.iconColor
                                    : (pomodoroWidget.isTimerSetup ? Variables.borderColor : "transparent")
                                border.width: pomodoroWidget.isTimerSetup ? 1 : 0

                                Behavior on color { ColorAnimation { duration: 140 } }
                                Behavior on border.color { ColorAnimation { duration: 140 } }

                                Row {
                                    anchors.centerIn: parent
                                    anchors.verticalCenterOffset: pomodoroWidget.isTimerSetup ? -3 : 0
                                    spacing: 0

                                    Repeater {
                                        model: 2

                                        delegate: Item {
                                            required property int index
                                            readonly property string ch: index === 0 ? unitGroup.d1Char : unitGroup.d2Char
                                            readonly property int targetDigit: {
                                                const parsed = parseInt(ch, 10);
                                                return isNaN(parsed) ? 0 : Math.max(0, Math.min(9, parsed));
                                            }

                                            width: digitMetrics.implicitWidth
                                            height: digitMetrics.implicitHeight
                                            clip: true

                                            Column {
                                                width: parent.width
                                                y: -targetDigit * parent.height

                                                Behavior on y {
                                                    NumberAnimation {
                                                        duration: Math.min(240, Variables.fadeAnimation)
                                                        easing.type: Easing.OutCubic
                                                    }
                                                }

                                                Repeater {
                                                    model: 10
                                                    delegate: Text {
                                                        required property int index
                                                        width: digitMetrics.implicitWidth
                                                        height: digitMetrics.implicitHeight
                                                        horizontalAlignment: Text.AlignHCenter
                                                        verticalAlignment: Text.AlignVCenter
                                                        text: index
                                                        color: (pomodoroWidget.isTimerSetup && unitMouse.containsMouse)
                                                            ? Variables.iconColor
                                                            : Variables.textColor
                                                        font.pixelSize: clockDisplayContainer.digitSize
                                                        font.bold: true
                                                        font.features: ({ "tnum": 1 })

                                                        Behavior on color { ColorAnimation { duration: 140 } }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                Text {
                                    anchors {
                                        bottom: parent.bottom
                                        bottomMargin: 2
                                        horizontalCenter: parent.horizontalCenter
                                    }
                                    text: unitGroup.modelData.suffix
                                    font.pixelSize: Variables.fontSize * 0.52
                                    font.weight: Font.DemiBold
                                    color: unitMouse.containsMouse ? Variables.iconColor : Variables.textColor
                                    opacity: pomodoroWidget.isTimerSetup ? (unitMouse.containsMouse ? 0.95 : 0.45) : 0.0

                                    Behavior on opacity { NumberAnimation { duration: 140 } }
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }

                                MouseArea {
                                    id: unitMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: pomodoroWidget.isTimerSetup && unitGroup.isUnitVisible
                                    cursorShape: enabled ? Qt.SizeVerCursor : Qt.ArrowCursor

                                    property real wheelAccum: 0

                                    onWheel: wheel => {
                                        wheelAccum += wheel.angleDelta.y;
                                        if (Math.abs(wheelAccum) >= 60) {
                                            const steps = wheelAccum > 0
                                                ? Math.floor(wheelAccum / 60)
                                                : Math.ceil(wheelAccum / 60);
                                            wheelAccum -= steps * 60;
                                            const multiplier = (wheel.modifiers & Qt.ShiftModifier) ? 5 : 1;
                                            pomodoroWidget.adjustTimerUnit(unitGroup.modelData.unit, steps * multiplier);
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: unitGroup.modelData.hasTrailingColon
                                anchors {
                                    left: unitPill.right
                                    leftMargin: 1
                                    verticalCenter: unitPill.verticalCenter
                                    verticalCenterOffset: pomodoroWidget.isTimerSetup ? -3 : 0
                                }
                                text: ":"
                                color: Variables.iconColor
                                font.pixelSize: clockDisplayContainer.digitSize * 0.9
                                font.bold: true
                                opacity: pomodoroWidget.isCurrentRunning ? colonPulse.colonOpacity : 0.85
                            }
                        }
                    }
                }

                QtObject {
                    id: colonPulse
                    property real colonOpacity: 1.0

                    SequentialAnimation on colonOpacity {
                        running: pomodoroWidget.isCurrentRunning
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.25; duration: 500; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0; duration: 500; easing.type: Easing.InOutSine }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: pomodoroWidget.activeMode === "stopwatch"
                text: "." + pomodoroWidget.msString
                color: Variables.textColor
                opacity: 0.8
                font.pixelSize: Variables.fontSize * 1.15
                font.bold: true
                font.features: ({ "tnum": 1 })
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            id: buttonRow
            Layout.alignment: Qt.AlignHCenter
            spacing: Variables.spacing * 1.75

            Rectangle {
                id: playPauseBtn
                Layout.preferredWidth: Variables.circleWidth * 1.85
                Layout.preferredHeight: Variables.circleHeight * 1.85
                radius: width / 2
                color: (playMouse.containsMouse && pomodoroWidget.canStartCurrent) ? Variables.iconColor : Variables.uiColor
                border.color: (playMouse.containsMouse && pomodoroWidget.canStartCurrent) ? Variables.iconColor : Variables.borderColor
                border.width: Variables.borderWidth
                opacity: pomodoroWidget.canStartCurrent ? 1.0 : 0.45
                transformOrigin: Item.Center

                scale: (playMouse.pressed && pomodoroWidget.canStartCurrent) ? 0.86 : 1.0
                Behavior on scale {
                    NumberAnimation {
                        duration: playMouse.pressed ? 90 : 300
                        easing.type: playMouse.pressed ? Easing.OutCubic : Easing.OutBack
                        easing.overshoot: 1.7
                    }
                }
                Behavior on color { ColorAnimation { duration: 140 } }
                Behavior on border.color { ColorAnimation { duration: 140 } }
                Behavior on opacity { NumberAnimation { duration: 140 } }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Variables.textColor
                    opacity: (playMouse.pressed && pomodoroWidget.canStartCurrent) ? 0.14 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                }

                Text {
                    anchors.centerIn: parent
                    text: ""
                    color: (playMouse.containsMouse && pomodoroWidget.canStartCurrent) ? Variables.uiColor : Variables.textColor
                    font.pixelSize: Variables.fontSize * 1.35
                    transformOrigin: Item.Center

                    opacity: pomodoroWidget.isCurrentRunning ? 1.0 : 0.0
                    scale: pomodoroWidget.isCurrentRunning ? 1.0 : 0.45

                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on opacity {
                        NumberAnimation { duration: 180; easing.type: Easing.InOutCubic }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 280
                            easing.type: pomodoroWidget.isCurrentRunning ? Easing.OutBack : Easing.InCubic
                            easing.overshoot: 1.5
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: ""
                    color: (playMouse.containsMouse && pomodoroWidget.canStartCurrent) ? Variables.uiColor : Variables.textColor
                    font.pixelSize: Variables.fontSize * 1.2
                    transformOrigin: Item.Center

                    opacity: pomodoroWidget.isCurrentRunning ? 0.0 : 1.0
                    scale: pomodoroWidget.isCurrentRunning ? 0.45 : 1.0

                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on opacity {
                        NumberAnimation { duration: 180; easing.type: Easing.InOutCubic }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 280
                            easing.type: !pomodoroWidget.isCurrentRunning ? Easing.OutBack : Easing.InCubic
                            easing.overshoot: 1.5
                        }
                    }
                }

                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: pomodoroWidget.canStartCurrent
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: pomodoroWidget.togglePlayPause()
                }
            }

            Rectangle {
                id: secondaryBtn
                readonly property bool isLapAction: pomodoroWidget.activeMode === "stopwatch" && pomodoroWidget.stopwatchIsRunning

                Layout.preferredWidth: Variables.circleWidth * 1.85
                Layout.preferredHeight: Variables.circleHeight * 1.85
                radius: width / 2
                color: secondaryMouse.containsMouse ? Variables.iconColor : Variables.uiColor
                border.color: secondaryMouse.containsMouse ? Variables.iconColor : Variables.borderColor
                border.width: Variables.borderWidth
                transformOrigin: Item.Center

                scale: secondaryMouse.pressed ? 0.86 : 1.0
                Behavior on scale {
                    NumberAnimation {
                        duration: secondaryMouse.pressed ? 90 : 300
                        easing.type: secondaryMouse.pressed ? Easing.OutCubic : Easing.OutBack
                        easing.overshoot: 1.7
                    }
                }
                Behavior on color { ColorAnimation { duration: 140 } }
                Behavior on border.color { ColorAnimation { duration: 140 } }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Variables.textColor
                    opacity: secondaryMouse.pressed ? 0.14 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                }

                Text {
                    id: resetIcon
                    anchors.centerIn: parent
                    text: ""
                    color: secondaryMouse.containsMouse ? Variables.uiColor : Variables.textColor
                    font.pixelSize: Variables.fontSize * 1.35
                    transformOrigin: Item.Center

                    opacity: secondaryBtn.isLapAction ? 0.0 : 1.0
                    scale: secondaryBtn.isLapAction ? 0.45 : 1.0

                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on opacity {
                        NumberAnimation { duration: 180; easing.type: Easing.InOutCubic }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 280
                            easing.type: !secondaryBtn.isLapAction ? Easing.OutBack : Easing.InCubic
                            easing.overshoot: 1.5
                        }
                    }

                    ParallelAnimation {
                        id: resetSpinAnim

                        NumberAnimation {
                            target: resetIcon
                            property: "rotation"
                            from: 0
                            to: -360
                            duration: 360
                            easing.type: Easing.OutCubic
                        }

                        SequentialAnimation {
                            NumberAnimation {
                                target: resetIcon
                                property: "scale"
                                to: 1.18
                                duration: 110
                                easing.type: Easing.OutQuad
                            }
                            NumberAnimation {
                                target: resetIcon
                                property: "scale"
                                to: 1.0
                                duration: 250
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.6
                            }
                        }
                    }
                }

                Text {
                    id: lapIcon
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 0
                    text: "󰈻"
                    color: secondaryMouse.containsMouse ? Variables.uiColor : Variables.textColor
                    font.pixelSize: Variables.fontSize * 1.35
                    transformOrigin: Item.Center

                    opacity: secondaryBtn.isLapAction ? 1.0 : 0.0
                    scale: secondaryBtn.isLapAction ? 1.0 : 0.45

                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on opacity {
                        NumberAnimation { duration: 180; easing.type: Easing.InOutCubic }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 280
                            easing.type: secondaryBtn.isLapAction ? Easing.OutBack : Easing.InCubic
                            easing.overshoot: 1.5
                        }
                    }

                    SequentialAnimation {
                        id: lapBounceAnim

                        ParallelAnimation {
                            NumberAnimation {
                                target: lapIcon
                                property: "anchors.verticalCenterOffset"
                                to: 5
                                duration: 90
                                easing.type: Easing.OutQuad
                            }
                            NumberAnimation {
                                target: lapIcon
                                property: "scale"
                                to: 1.15
                                duration: 90
                                easing.type: Easing.OutQuad
                            }
                        }

                        ParallelAnimation {
                            NumberAnimation {
                                target: lapIcon
                                property: "anchors.verticalCenterOffset"
                                to: 0
                                duration: 260
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.8
                            }
                            NumberAnimation {
                                target: lapIcon
                                property: "scale"
                                to: 1.0
                                duration: 260
                                easing.type: Easing.OutBack
                            }
                        }
                    }
                }

                MouseArea {
                    id: secondaryMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pomodoroWidget.handleSecondaryAction()
                }
            }
        }
    }
}
