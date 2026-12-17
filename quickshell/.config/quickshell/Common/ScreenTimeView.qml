import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../Services"
import "../"

Item {
    id: viewRoot

    property bool embedded: false
    signal closeRequested()

    readonly property real maxAvailW: (Variables.monitor && Variables.monitor.width > 0
        ? Variables.monitor.width
        : Variables.referenceScreenWidth) - (Variables.frameBorderWidth * 4) - (Variables.width * 2)
    readonly property real maxAvailH: (Variables.monitor && Variables.monitor.height > 0
        ? Variables.monitor.height
        : Variables.referenceScreenHeight) - (Variables.frameBorderWidth * 4) - (Variables.height * 2)

    property string activeTab: "daily" // "daily" | "weekly" | "limits"
    property string appPickerMode: ""   // "" | "limit" | "exclude"
    property string pickerQuery: ""
    property int hoveredHourlySlot: -1
    property int hoveredWeekBar: -1
    property int heatHoverDay: -1
    property int heatHoverHour: -1

    // Smooth transition progress properties (0.0 -> 1.0)
    property real dailyFocus: activeTab === "daily" ? 1.0 : 0.0
    property real weeklyFocus: activeTab === "weekly" ? 1.0 : 0.0
    property real limitsFocus: activeTab === "limits" ? 1.0 : 0.0
    property real appViewFocus: ScreenTimeService.selectedAppClass !== "" ? 1.0 : 0.0
    property real appHeaderFocus: (ScreenTimeService.selectedAppClass !== "" && activeTab !== "limits") ? 1.0 : 0.0
    property real dateNavFocus: activeTab !== "limits" ? 1.0 : 0.0
    property real pickerFocus: appPickerMode !== "" ? 1.0 : 0.0

    Behavior on dailyFocus { NumberAnimation { duration: 420; easing.type: Easing.OutExpo } }
    Behavior on weeklyFocus { NumberAnimation { duration: 420; easing.type: Easing.OutExpo } }
    Behavior on limitsFocus { NumberAnimation { duration: 420; easing.type: Easing.OutExpo } }
    Behavior on appViewFocus { NumberAnimation { duration: 420; easing.type: Easing.OutExpo } }
    Behavior on appHeaderFocus { NumberAnimation { duration: 360; easing.type: Easing.OutExpo } }
    Behavior on dateNavFocus { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    Behavior on pickerFocus { NumberAnimation { duration: 340; easing.type: Easing.OutExpo } }

    // Content-driven Notch dimensions (Notch animates implicitWidth/implicitHeight smoothly)
    readonly property real desiredWidth: {
        if (appPickerMode !== "") return Math.min(Variables.scaled(560), maxAvailW);
        if (activeTab === "limits") return Math.min(Variables.scaled(680), maxAvailW);
        if (activeTab === "weekly") return Math.min(Variables.scaled(940), maxAvailW);
        if (ScreenTimeService.selectedAppClass !== "") return Math.min(Variables.scaled(820), maxAvailW);
        return Math.min(Variables.scaled(860), maxAvailW);
    }

    readonly property real desiredHeight: {
        if (appPickerMode !== "") return Math.min(Variables.scaled(430), maxAvailH);
        if (activeTab === "limits") {
            const extraRows = Math.min(6, limitedClasses.length + ScreenTimeService.excludedApps.length);
            return Math.min(maxAvailH, Math.max(Variables.scaled(430), Variables.scaled(405) + extraRows * Variables.scaled(44)));
        }
        if (activeTab === "weekly") {
            const wkRows = Math.min(4, ScreenTimeService.weekApps.length);
            return Math.min(maxAvailH, Math.max(Variables.scaled(460), Variables.scaled(410) + wkRows * Variables.scaled(44)));
        }
        if (ScreenTimeService.selectedAppClass !== "") {
            return Math.min(Variables.scaled(465), maxAvailH);
        }
        const appRows = Math.min(4, ScreenTimeService.topApps.length);
        return Math.min(maxAvailH, Math.max(Variables.scaled(425), Variables.scaled(395) + appRows * Variables.scaled(52)));
    }

    implicitWidth: desiredWidth
    implicitHeight: desiredHeight

    readonly property var tabs: [
        { id: "daily", label: "Daily", icon: "󰔟" },
        { id: "weekly", label: "Weekly", icon: "󰃭" },
        { id: "limits", label: "Limits", icon: "󰒓" }
    ]

    readonly property int activeTabIndex: {
        for (let i = 0; i < tabs.length; i++) {
            if (tabs[i].id === activeTab) return i;
        }
        return 0;
    }

    readonly property var limitedClasses: Object.keys(ScreenTimeService.appLimits)
    readonly property var filteredPickerApps: {
        const all = ScreenTimeService.installedAppList();
        const q = pickerQuery.trim().toLowerCase();
        const mode = appPickerMode;
        const out = [];
        for (let i = 0; i < all.length; i++) {
            const a = all[i];
            if (mode === "limit" && ScreenTimeService.appLimitFor(a.class) > 0) continue;
            if (mode === "exclude" && ScreenTimeService.isAppExcluded(a.class)) continue;
            if (q && !(a.name || "").toLowerCase().includes(q) && !(a.class || "").toLowerCase().includes(q)) continue;
            out.push(a);
            if (out.length >= 60) break;
        }
        return out;
    }

    function openPicker(mode) {
        pickerQuery = "";
        if (pickerLoader.item)
            pickerLoader.item.pickerField.text = "";
        appPickerMode = mode;
        Qt.callLater(() => {
            if (pickerLoader.item)
                pickerLoader.item.pickerField.forceInputFocus();
        });
    }

    function closePicker() {
        appPickerMode = "";
        pickerQuery = "";
        if (pickerLoader.item)
            pickerLoader.item.pickerField.text = "";
        viewRoot.forceActiveFocus();
    }

    function applyPickedApp(appClass) {
        if (appPickerMode === "limit") {
            ScreenTimeService.setAppLimit(appClass, 3600);
        } else if (appPickerMode === "exclude") {
            ScreenTimeService.setAppExcluded(appClass, true);
        }
        closePicker();
    }

    function handleEscape() {
        if (appPickerMode !== "") {
            closePicker();
            return true;
        }
        if (ScreenTimeService.selectedAppClass !== "") {
            ScreenTimeService.clearSelectedApp();
            return true;
        }
        if (!embedded) {
            closeRequested();
            return true;
        }
        return false;
    }

    Keys.onEscapePressed: event => {
        if (handleEscape()) event.accepted = true;
    }

    Keys.onLeftPressed: {
        if (appPickerMode === "" && activeTab !== "limits") {
            ScreenTimeService.changeDay(activeTab === "weekly" ? -7 : -1);
        }
    }

    Keys.onRightPressed: {
        if (appPickerMode === "" && activeTab !== "limits") {
            ScreenTimeService.changeDay(activeTab === "weekly" ? 7 : 1);
        }
    }

    // Reusable app icon + monogram fallback badge
    component AppIconBadge: Rectangle {
        id: badgeRoot
        property string iconName: ""
        property string appName: "?"
        property real boxSize: Variables.scaled(32)
        property color badgeBg: Variables.uiColor

        implicitWidth: boxSize
        implicitHeight: boxSize
        Layout.preferredWidth: boxSize
        Layout.preferredHeight: boxSize
        radius: Math.round(boxSize * 0.3)
        color: badgeBg
        border.color: Variables.borderColor
        border.width: 1
        clip: true

        Image {
            id: appImg
            anchors.fill: parent
            anchors.margins: Math.max(2, Math.round(badgeRoot.boxSize * 0.14))
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            sourceSize: Qt.size(appImg.width, appImg.height)
            source: ScreenTimeService.iconSource(badgeRoot.iconName)
            visible: source !== "" && status === Image.Ready
        }

        Text {
            anchors.centerIn: parent
            visible: !appImg.visible
            text: badgeRoot.appName ? badgeRoot.appName.charAt(0).toUpperCase() : "?"
            color: Variables.iconColor
            font.pixelSize: Math.max(10, Math.round(badgeRoot.boxSize * 0.44))
            font.bold: true
        }
    }

    // Reusable tactile circular icon button
    component CircleBtn: Rectangle {
        id: circleBtn
        property string glyph: ""
        property real btnSize: Variables.circleHeight * 1.4
        property bool activeHighlight: false
        property bool btnEnabled: true
        signal clicked()

        implicitWidth: btnSize
        implicitHeight: btnSize
        Layout.preferredWidth: btnSize
        Layout.preferredHeight: btnSize
        radius: width / 2
        color: activeHighlight
            ? Variables.iconColor
            : ((btnMouse.containsMouse && btnEnabled) ? Variables.iconColor : Variables.backgroundColorUI)
        border.color: (btnMouse.containsMouse && btnEnabled) ? Variables.buttonColor : Variables.borderColor
        border.width: Variables.borderWidth
        opacity: btnEnabled ? 1.0 : 0.4
        scale: (btnMouse.pressed && btnEnabled) ? 0.9 : ((btnMouse.containsMouse && btnEnabled) ? 1.05 : 1.0)

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale {
            NumberAnimation {
                duration: Variables.activeDurationUI * 0.45
                easing.type: Variables.activeAnimationUI
            }
        }

        Text {
            anchors.centerIn: parent
            text: circleBtn.glyph
            font.pixelSize: Variables.fontSize * 0.85
            font.bold: true
            color: (circleBtn.activeHighlight || (btnMouse.containsMouse && circleBtn.btnEnabled))
                ? Variables.uiColor
                : Variables.iconColor

            Behavior on color { ColorAnimation { duration: 140 } }
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: circleBtn.btnEnabled
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: circleBtn.clicked()
        }
    }

    // Reusable limit stepper (-15m | value | +15m)
    component LimitStepper: RowLayout {
        id: stepper
        property int secondsValue: 0
        property int minSeconds: 0
        property int maxSeconds: 1440 * 60
        property int stepSeconds: 15 * 60
        property string zeroLabel: "Off"
        signal adjusted(int nextSeconds)

        spacing: Variables.spacing * 0.35

        CircleBtn {
            btnSize: Variables.scaled(28)
            glyph: "−"
            btnEnabled: stepper.secondsValue > stepper.minSeconds
            onClicked: {
                const next = Math.max(stepper.minSeconds, stepper.secondsValue - stepper.stepSeconds);
                stepper.adjusted(next);
            }
        }

        Rectangle {
            Layout.preferredWidth: Variables.scaled(84)
            Layout.preferredHeight: Variables.scaled(28)
            radius: height / 2
            color: Variables.uiColor
            border.color: stepper.secondsValue > 0 ? Variables.iconColor : Variables.borderColor
            border.width: 1

            Behavior on border.color { ColorAnimation { duration: 140 } }

            Text {
                anchors.centerIn: parent
                text: stepper.secondsValue <= 0
                    ? stepper.zeroLabel
                    : ScreenTimeService.formatTime(stepper.secondsValue)
                color: Variables.textColor
                opacity: stepper.secondsValue > 0 ? 1.0 : 0.6
                font.pixelSize: Variables.fontSize * 0.78
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }
        }

        CircleBtn {
            btnSize: Variables.scaled(28)
            glyph: "+"
            btnEnabled: stepper.secondsValue < stepper.maxSeconds
            onClicked: {
                const next = Math.min(stepper.maxSeconds, stepper.secondsValue + stepper.stepSeconds);
                stepper.adjusted(next);
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: viewRoot.embedded ? 0 : Variables.spacing * 0.5
        spacing: Variables.spacing * 0.85

        // HEADER BAR
        RowLayout {
            Layout.fillWidth: true
            spacing: Variables.spacing * 0.75

            // Left: Animated swap between "All Apps" title and "Selected App" header
            Item {
                id: headerLeftSlot
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                Layout.preferredHeight: Math.max(Variables.circleHeight * 1.45, allAppsTitleCol.implicitHeight + Variables.scaled(4), selectedAppTitleCol.implicitHeight + Variables.scaled(4))

                RowLayout {
                    anchors.fill: parent
                    spacing: Variables.spacing * 0.6
                    opacity: 1.0 - viewRoot.appHeaderFocus
                    visible: opacity > 0.01
                    enabled: opacity > 0.5
                    transform: Translate { x: Variables.scaled(-16) * viewRoot.appHeaderFocus }

                    Rectangle {
                        Layout.preferredWidth: Variables.circleWidth * 1.4
                        Layout.preferredHeight: Variables.circleHeight * 1.4
                        Layout.alignment: Qt.AlignVCenter
                        radius: width / 2
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        Text {
                            anchors.centerIn: parent
                            text: "󰔟"
                            font.pixelSize: Variables.fontSize
                            color: Variables.iconColor
                        }
                    }

                    ColumnLayout {
                        id: allAppsTitleCol
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Variables.scaled(1)

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: "Screen Time"
                            color: Variables.textColor
                            font.pixelSize: Variables.fontSize
                            font.bold: true
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: {
                                if (!Variables.screenTimeEnabled) return "Tracking paused";
                                const cur = ScreenTimeService.liveCurrentApp;
                                return (cur && cur !== "Desktop" && cur !== "Quickshell")
                                    ? ("Active: " + cur)
                                    : "Hyprland focus tracker";
                            }
                            color: Variables.textColor
                            opacity: 0.62
                            font.pixelSize: Variables.fontSize * 0.7
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    spacing: Variables.spacing * 0.6
                    opacity: viewRoot.appHeaderFocus
                    visible: opacity > 0.01
                    enabled: opacity > 0.5
                    transform: Translate { x: Variables.scaled(16) * (1.0 - viewRoot.appHeaderFocus) }

                    CircleBtn {
                        Layout.alignment: Qt.AlignVCenter
                        glyph: "󰁍"
                        onClicked: ScreenTimeService.clearSelectedApp()
                    }

                    AppIconBadge {
                        Layout.alignment: Qt.AlignVCenter
                        boxSize: Variables.circleHeight * 1.4
                        iconName: ScreenTimeService.selectedAppIcon
                        appName: ScreenTimeService.selectedAppName
                        badgeBg: Variables.backgroundColorUI
                    }

                    ColumnLayout {
                        id: selectedAppTitleCol
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Variables.scaled(1)

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: ScreenTimeService.selectedAppName || ScreenTimeService.selectedAppClass
                            color: Variables.textColor
                            font.pixelSize: Variables.fontSize
                            font.bold: true
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: ScreenTimeService.selectedAppClass
                            color: Variables.textColor
                            opacity: 0.62
                            font.pixelSize: Variables.fontSize * 0.7
                        }
                    }
                }
            }

            // Center: Segmented Mode Switcher
            Rectangle {
                id: tabBar
                Layout.preferredWidth: Variables.scaled(276)
                Layout.preferredHeight: Variables.circleHeight * 1.4
                radius: height / 2
                color: Variables.backgroundColorUI
                border.color: Variables.borderColor
                border.width: Variables.borderWidth

                readonly property real inset: Variables.borderWidth + 2
                readonly property real segW: (width - inset * 2) / viewRoot.tabs.length

                Rectangle {
                    y: tabBar.inset
                    x: tabBar.inset + (viewRoot.activeTabIndex * tabBar.segW)
                    width: tabBar.segW
                    height: tabBar.height - (tabBar.inset * 2)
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
                    anchors.margins: tabBar.inset

                    Repeater {
                        model: viewRoot.tabs

                        delegate: Item {
                            required property var modelData
                            required property int index
                            readonly property bool selected: viewRoot.activeTab === modelData.id

                            width: tabBar.segW
                            height: parent.height

                            Row {
                                anchors.centerIn: parent
                                spacing: Variables.scaled(5)

                                Text {
                                    text: modelData.icon
                                    font.pixelSize: Variables.fontSize * 0.82
                                    color: selected ? Variables.uiColor : (tabMouse.containsMouse ? Variables.iconColor : Variables.textColor)
                                    anchors.verticalCenter: parent.verticalCenter
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }

                                Text {
                                    text: modelData.label
                                    font.pixelSize: Variables.fontSize * 0.78
                                    font.weight: selected ? Font.DemiBold : Font.Medium
                                    color: selected ? Variables.uiColor : (tabMouse.containsMouse ? Variables.iconColor : Variables.textColor)
                                    anchors.verticalCenter: parent.verticalCenter
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                            }

                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    viewRoot.appPickerMode = "";
                                    viewRoot.activeTab = modelData.id;
                                }
                            }
                        }
                    }
                }
            }

            // Right: Animated Date navigator + optional Close button
            RowLayout {
                spacing: Variables.spacing * 0.45

                Item {
                    id: dateNavClip
                    Layout.preferredHeight: Variables.circleHeight * 1.4
                    Layout.preferredWidth: dateNavRow.implicitWidth * viewRoot.dateNavFocus
                    opacity: viewRoot.dateNavFocus
                    visible: opacity > 0.01
                    enabled: opacity > 0.5
                    clip: true

                    RowLayout {
                        id: dateNavRow
                        height: parent.height
                        spacing: Variables.spacing * 0.35

                        CircleBtn {
                            glyph: "󰅁"
                            onClicked: ScreenTimeService.changeDay(viewRoot.activeTab === "weekly" ? -7 : -1)
                        }

                        Rectangle {
                            Layout.preferredHeight: Variables.circleHeight * 1.4
                            implicitWidth: Math.max(Variables.scaled(94), dateLabel.implicitWidth + Variables.spacing * 1.5)
                            radius: height / 2
                            color: datePillMouse.containsMouse && !ScreenTimeService.isTodaySelected
                                ? Variables.iconColor
                                : Variables.backgroundColorUI
                            border.color: Variables.borderColor
                            border.width: Variables.borderWidth

                            Behavior on color { ColorAnimation { duration: 140 } }
                            Behavior on implicitWidth { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                            Text {
                                id: dateLabel
                                anchors.centerIn: parent
                                text: viewRoot.activeTab === "weekly" && ScreenTimeService.weekRange
                                    ? ScreenTimeService.weekRange
                                    : ScreenTimeService.fancyDate(ScreenTimeService.selectedDate)
                                color: (datePillMouse.containsMouse && !ScreenTimeService.isTodaySelected)
                                    ? Variables.uiColor
                                    : Variables.textColor
                                font.pixelSize: Variables.fontSize * 0.78
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: datePillMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: ScreenTimeService.isTodaySelected ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: if (!ScreenTimeService.isTodaySelected) ScreenTimeService.goToToday()
                            }
                        }

                        CircleBtn {
                            glyph: "󰅂"
                            btnEnabled: !ScreenTimeService.isTodaySelected
                            onClicked: ScreenTimeService.changeDay(viewRoot.activeTab === "weekly" ? 7 : 1)
                        }
                    }
                }

                CircleBtn {
                    visible: !viewRoot.embedded
                    glyph: "✕"
                    onClicked: viewRoot.closeRequested()
                }
            }
        }

        // MAIN ANIMATED CONTENT STACK
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Loader {
                id: dailyLoader
                anchors.fill: parent
                // Content stays alive through the tab fade so exit
                // animations show live content; unloaded otherwise.
                active: viewRoot.activeTab === "daily" || viewRoot.dailyFocus > 0.02
                sourceComponent: ColumnLayout {
                anchors.fill: parent
                spacing: Variables.spacing * 0.75
                opacity: viewRoot.dailyFocus
                visible: opacity > 0.005
                enabled: opacity > 0.6
                scale: 0.96 + (0.04 * viewRoot.dailyFocus)
                transform: Translate { x: Variables.scaled(-32) * (1.0 - viewRoot.dailyFocus) }

                // Top Metrics Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Variables.spacing * 0.75

                    // Hero Total Card
                    Rectangle {
                        id: heroTotalCard
                        Layout.fillWidth: true
                        Layout.preferredWidth: 2
                        Layout.preferredHeight: Variables.scaled(102)
                        radius: Variables.settingsCardRadius
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        readonly property int diff: ScreenTimeService.totalSeconds - ScreenTimeService.yesterdaySeconds
                        readonly property int limit: ScreenTimeService.activeLimitSeconds
                        readonly property bool overLimit: limit > 0 && ScreenTimeService.totalSeconds >= limit

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Variables.spacing
                            spacing: Variables.scaled(4)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Variables.spacing * 0.75

                                Text {
                                    text: ScreenTimeService.formatTime(ScreenTimeService.totalSeconds)
                                    color: Variables.textColor
                                    font.pixelSize: Variables.fontSize * 1.8
                                    font.bold: true
                                    font.features: ({ "tnum": 1 })
                                }

                                Rectangle {
                                    Layout.preferredHeight: Variables.scaled(22)
                                    implicitWidth: deltaRow.implicitWidth + Variables.spacing
                                    radius: height / 2
                                    color: Variables.uiColor
                                    border.color: Variables.borderColor
                                    border.width: 1

                                    Behavior on implicitWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                                    Row {
                                        id: deltaRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        Text {
                                            visible: ScreenTimeService.yesterdaySeconds > 0 && heroTotalCard.diff !== 0
                                            text: heroTotalCard.diff > 0 ? "↑" : "↓"
                                            color: heroTotalCard.diff > 0 ? Variables.buttonColor : Variables.iconColor
                                            font.pixelSize: Variables.fontSize * 0.72
                                            font.bold: true
                                        }

                                        Text {
                                            text: {
                                                const yest = ScreenTimeService.yesterdaySeconds;
                                                const cur = ScreenTimeService.totalSeconds;
                                                if (cur === 0 && yest === 0) return "No activity";
                                                if (yest === 0) return "First day logged";
                                                const d = cur - yest;
                                                if (d === 0) return "Same as previous day";
                                                return ScreenTimeService.formatTime(Math.abs(d)) + (d > 0 ? " more" : " less") + " vs prev";
                                            }
                                            color: Variables.textColor
                                            opacity: 0.78
                                            font.pixelSize: Variables.fontSize * 0.7
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }
                            }

                            Item { Layout.fillHeight: true }

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Variables.scaled(24)

                                ColumnLayout {
                                    anchors.fill: parent
                                    opacity: heroTotalCard.limit > 0 ? 1.0 : 0.0
                                    visible: opacity > 0.01
                                    spacing: Variables.scaled(3)
                                    Behavior on opacity { NumberAnimation { duration: 220 } }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Variables.scaled(6)
                                        radius: height / 2
                                        color: Variables.uiColor
                                        border.color: Variables.borderColor
                                        border.width: 1

                                        Rectangle {
                                            height: parent.height
                                            width: parent.width * Math.min(1, ScreenTimeService.totalSeconds / Math.max(1, heroTotalCard.limit))
                                            radius: parent.radius
                                            color: heroTotalCard.overLimit ? Variables.buttonColor : Variables.iconColor
                                            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                                            Behavior on color { ColorAnimation { duration: 200 } }
                                        }
                                    }

                                    Text {
                                        text: heroTotalCard.overLimit
                                            ? ("Daily limit reached (" + ScreenTimeService.formatTime(heroTotalCard.limit) + ")")
                                            : (ScreenTimeService.formatTime(ScreenTimeService.totalSeconds) + " / " + ScreenTimeService.formatTime(heroTotalCard.limit) + " daily limit")
                                        color: heroTotalCard.overLimit ? Variables.buttonColor : Variables.textColor
                                        opacity: heroTotalCard.overLimit ? 0.95 : 0.65
                                        font.pixelSize: Variables.fontSize * 0.68
                                        font.features: ({ "tnum": 1 })
                                    }
                                }

                                Text {
                                    anchors.bottom: parent.bottom
                                    opacity: heroTotalCard.limit <= 0 ? 0.6 : 0.0
                                    visible: opacity > 0.01
                                    text: ScreenTimeService.selectedAppClass !== ""
                                        ? "Total focus in this app"
                                        : (ScreenTimeService.weekRange ? ("Week of " + ScreenTimeService.weekRange) : "Daily screen time")
                                    color: Variables.textColor
                                    font.pixelSize: Variables.fontSize * 0.7
                                    Behavior on opacity { NumberAnimation { duration: 220 } }
                                }
                            }
                        }
                    }

                    // Peak Hour Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: Variables.scaled(102)
                        radius: Variables.settingsCardRadius
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Variables.spacing
                            spacing: Variables.scaled(4)

                            Text {
                                text: "PEAK HOUR"
                                color: Variables.iconColor
                                font.pixelSize: Variables.fontSize * 0.66
                                font.bold: true
                                font.letterSpacing: 1.2
                            }

                            Item { Layout.fillHeight: true }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: ScreenTimeService.peakHourToday
                                color: Variables.textColor
                                font.pixelSize: Variables.fontSize * 1.05
                                font.bold: true
                                font.features: ({ "tnum": 1 })
                            }

                            Text {
                                text: "Busiest 1h block"
                                color: Variables.textColor
                                opacity: 0.6
                                font.pixelSize: Variables.fontSize * 0.68
                            }
                        }
                    }

                    // Daily Average Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: Variables.scaled(102)
                        radius: Variables.settingsCardRadius
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Variables.spacing
                            spacing: Variables.scaled(4)

                            Text {
                                text: "DAILY AVERAGE"
                                color: Variables.iconColor
                                font.pixelSize: Variables.fontSize * 0.66
                                font.bold: true
                                font.letterSpacing: 1.2
                            }

                            Item { Layout.fillHeight: true }

                            Text {
                                text: ScreenTimeService.formatTime(ScreenTimeService.averageSeconds)
                                color: Variables.textColor
                                font.pixelSize: Variables.fontSize * 1.25
                                font.bold: true
                                font.features: ({ "tnum": 1 })
                            }

                            Text {
                                text: "Active days this week"
                                color: Variables.textColor
                                opacity: 0.6
                                font.pixelSize: Variables.fontSize * 0.68
                            }
                        }
                    }
                }

                // Middle Charts Row: 48-Slot Hourly Timeline + 7-Day Week Strip
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Variables.spacing * 0.75

                    // Hourly Activity (48 slots)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1.45
                        Layout.preferredHeight: Variables.scaled(140)
                        radius: Variables.settingsCardRadius
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Variables.spacing * 0.85
                            spacing: Variables.scaled(6)

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "HOURLY ACTIVITY"
                                    color: Variables.iconColor
                                    font.pixelSize: Variables.fontSize * 0.66
                                    font.bold: true
                                    font.letterSpacing: 1.2
                                }
                                Text {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 0
                                    Layout.minimumWidth: 0
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideLeft
                                    text: viewRoot.hoveredHourlySlot >= 0
                                        ? (ScreenTimeService.formatSlot(viewRoot.hoveredHourlySlot) + " · " + ScreenTimeService.formatTime(ScreenTimeService.hourlyData[viewRoot.hoveredHourlySlot] || 0))
                                        : "Hover bars to inspect"
                                    color: Variables.textColor
                                    opacity: viewRoot.hoveredHourlySlot >= 0 ? 0.95 : 0.5
                                    font.pixelSize: Variables.fontSize * 0.68
                                    font.features: ({ "tnum": 1 })
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: Variables.scaled(2)

                                Repeater {
                                    model: 48

                                    delegate: Item {
                                        required property int index
                                        readonly property real val: Number(ScreenTimeService.hourlyData[index]) || 0
                                        readonly property real ratio: Math.min(1.0, val / Math.max(ScreenTimeService.maxHourlyTotal, 1))
                                        readonly property bool hovered: viewRoot.hoveredHourlySlot === index

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        Rectangle {
                                            anchors.bottom: parent.bottom
                                            width: parent.width
                                            height: val > 0 ? Math.max(Variables.scaled(5), parent.height * ratio * viewRoot.dailyFocus) : Variables.scaled(3)
                                            radius: Variables.scaled(2)
                                            color: hovered
                                                ? Variables.buttonColor
                                                : (val > 0 ? Variables.iconColor : Variables.uiColor)
                                            opacity: val > 0 ? (hovered ? 1.0 : 0.88) : 0.6

                                            Behavior on height { NumberAnimation { duration: 360; easing.type: Easing.OutQuint } }
                                            Behavior on color { ColorAnimation { duration: 120 } }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onEntered: viewRoot.hoveredHourlySlot = index
                                            onExited: if (viewRoot.hoveredHourlySlot === index) viewRoot.hoveredHourlySlot = -1
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "00:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                                Item { Layout.fillWidth: true }
                                Text { text: "06:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                                Item { Layout.fillWidth: true }
                                Text { text: "12:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                                Item { Layout.fillWidth: true }
                                Text { text: "18:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                                Item { Layout.fillWidth: true }
                                Text { text: "23:30"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                            }
                        }
                    }

                    // 7-Day Week Strip (clickable bars)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: Variables.scaled(140)
                        radius: Variables.settingsCardRadius
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Variables.spacing * 0.85
                            spacing: Variables.scaled(6)

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "THIS WEEK"
                                    color: Variables.iconColor
                                    font.pixelSize: Variables.fontSize * 0.66
                                    font.bold: true
                                    font.letterSpacing: 1.2
                                }
                                Text {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 0
                                    Layout.minimumWidth: 0
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideLeft
                                    text: {
                                        if (viewRoot.hoveredWeekBar >= 0 && ScreenTimeService.weekData[viewRoot.hoveredWeekBar]) {
                                            const item = ScreenTimeService.weekData[viewRoot.hoveredWeekBar];
                                            return item.day + " · " + ScreenTimeService.formatTime(item.total);
                                        }
                                        return ScreenTimeService.formatTime(ScreenTimeService.weekTotalSeconds) + " total";
                                    }
                                    color: Variables.textColor
                                    opacity: viewRoot.hoveredWeekBar >= 0 ? 0.95 : 0.6
                                    font.pixelSize: Variables.fontSize * 0.68
                                    font.features: ({ "tnum": 1 })
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: Variables.spacing * 0.5

                                Repeater {
                                    model: ScreenTimeService.weekData

                                    delegate: Item {
                                        required property var modelData
                                        required property int index
                                        readonly property real val: Number(modelData.total) || 0
                                        readonly property real ratio: Math.min(1.0, val / Math.max(ScreenTimeService.maxWeekTotal, 1))
                                        readonly property bool isTarget: Boolean(modelData.is_target)
                                        readonly property bool isFuture: String(modelData.date || "") > ScreenTimeService.todayIso
                                        readonly property bool hovered: viewRoot.hoveredWeekBar === index

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        ColumnLayout {
                                            anchors.fill: parent
                                            spacing: Variables.scaled(4)

                                            Item {
                                                Layout.fillWidth: true
                                                Layout.fillHeight: true

                                                Rectangle {
                                                    anchors.bottom: parent.bottom
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    width: Math.min(parent.width, Variables.scaled(28))
                                                    height: val > 0 ? Math.max(Variables.scaled(8), parent.height * ratio * viewRoot.dailyFocus) : Variables.scaled(4)
                                                    radius: Variables.scaled(6)
                                                    color: isTarget
                                                        ? Variables.iconColor
                                                        : (hovered ? Variables.buttonColor : (val > 0 ? Variables.lockscreenColor : Variables.uiColor))
                                                    border.color: isTarget ? Variables.textColor : "transparent"
                                                    border.width: isTarget ? 1 : 0
                                                    opacity: isFuture ? 0.35 : (val > 0 ? 0.92 : 0.6)

                                                    Behavior on height { NumberAnimation { duration: 360; easing.type: Easing.OutQuint } }
                                                    Behavior on color { ColorAnimation { duration: 120 } }
                                                }
                                            }

                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: modelData.day || ""
                                                color: isTarget ? Variables.iconColor : Variables.textColor
                                                opacity: isTarget ? 1.0 : (isFuture ? 0.35 : 0.7)
                                                font.pixelSize: Variables.fontSize * 0.65
                                                font.bold: isTarget
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: !isFuture
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onEntered: viewRoot.hoveredWeekBar = index
                                            onExited: if (viewRoot.hoveredWeekBar === index) viewRoot.hoveredWeekBar = -1
                                            onClicked: ScreenTimeService.changeToDate(modelData.date)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Bottom Section: Animated cross-slide between Top Apps List and App Controls
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Variables.settingsCardRadius
                    color: Variables.backgroundColorUI
                    border.color: Variables.borderColor
                    border.width: Variables.borderWidth
                    clip: true

                    // Single App Controls View
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Variables.spacing
                        spacing: Variables.spacing * 0.75
                        opacity: viewRoot.appViewFocus
                        visible: opacity > 0.005
                        enabled: opacity > 0.5
                        scale: 0.96 + (0.04 * viewRoot.appViewFocus)
                        transform: Translate { x: Variables.scaled(28) * (1.0 - viewRoot.appViewFocus) }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "APP CONTROLS · " + ScreenTimeService.selectedAppName.toUpperCase()
                                color: Variables.iconColor
                                font.pixelSize: Variables.fontSize * 0.68
                                font.bold: true
                                font.letterSpacing: 1.2
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                Layout.preferredHeight: Variables.scaled(26)
                                implicitWidth: backLabel.implicitWidth + Variables.spacing * 1.4
                                radius: height / 2
                                color: backBtnMouse.containsMouse ? Variables.iconColor : Variables.uiColor
                                border.color: Variables.borderColor
                                border.width: 1

                                Behavior on color { ColorAnimation { duration: 140 } }

                                Text {
                                    id: backLabel
                                    anchors.centerIn: parent
                                    text: "← Back to all apps"
                                    color: backBtnMouse.containsMouse ? Variables.uiColor : Variables.textColor
                                    font.pixelSize: Variables.fontSize * 0.72
                                    font.weight: Font.DemiBold
                                }

                                MouseArea {
                                    id: backBtnMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ScreenTimeService.clearSelectedApp()
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Variables.spacing

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Variables.scaled(56)
                                radius: Variables.radius * 0.65
                                color: Variables.uiColor
                                border.color: Variables.borderColor
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Variables.spacing
                                    anchors.rightMargin: Variables.spacing

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            text: "Daily App Limit"
                                            color: Variables.textColor
                                            font.pixelSize: Variables.fontSize * 0.82
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            text: "Notify when usage crosses this threshold"
                                            color: Variables.textColor
                                            opacity: 0.6
                                            font.pixelSize: Variables.fontSize * 0.68
                                        }
                                    }

                                    LimitStepper {
                                        secondsValue: ScreenTimeService.appLimitFor(ScreenTimeService.selectedAppClass)
                                        onAdjusted: next => ScreenTimeService.setAppLimit(ScreenTimeService.selectedAppClass, next)
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: Variables.scaled(220)
                                Layout.preferredHeight: Variables.scaled(56)
                                radius: Variables.radius * 0.65
                                color: excludeToggleMouse.containsMouse ? Variables.iconColor : Variables.uiColor
                                border.color: ScreenTimeService.isAppExcluded(ScreenTimeService.selectedAppClass)
                                    ? Variables.buttonColor
                                    : Variables.borderColor
                                border.width: 1

                                Behavior on color { ColorAnimation { duration: 140 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: Variables.spacing * 0.5

                                    Text {
                                        text: ScreenTimeService.isAppExcluded(ScreenTimeService.selectedAppClass) ? "󰈈" : "󰈉"
                                        color: excludeToggleMouse.containsMouse ? Variables.uiColor : Variables.iconColor
                                        font.pixelSize: Variables.fontSize
                                    }

                                    Text {
                                        text: ScreenTimeService.isAppExcluded(ScreenTimeService.selectedAppClass)
                                            ? "Excluded from tracking"
                                            : "Exclude from tracking"
                                        color: excludeToggleMouse.containsMouse ? Variables.uiColor : Variables.textColor
                                        font.pixelSize: Variables.fontSize * 0.78
                                        font.weight: Font.DemiBold
                                    }
                                }

                                MouseArea {
                                    id: excludeToggleMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const cls = ScreenTimeService.selectedAppClass;
                                        ScreenTimeService.setAppExcluded(cls, !ScreenTimeService.isAppExcluded(cls));
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // All Apps Top List
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Variables.spacing * 0.85
                        spacing: Variables.scaled(6)
                        opacity: 1.0 - viewRoot.appViewFocus
                        visible: opacity > 0.005
                        enabled: opacity > 0.5
                        scale: 0.96 + (0.04 * (1.0 - viewRoot.appViewFocus))
                        transform: Translate { x: Variables.scaled(-28) * viewRoot.appViewFocus }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "TOP APPS"
                                color: Variables.iconColor
                                font.pixelSize: Variables.fontSize * 0.66
                                font.bold: true
                                font.letterSpacing: 1.2
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: ScreenTimeService.topApps.length + " tracked · click app to inspect"
                                color: Variables.textColor
                                opacity: 0.55
                                font.pixelSize: Variables.fontSize * 0.66
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: dailyAppsList
                                reuseItems: true
                                anchors.fill: parent
                                spacing: Variables.scaled(6)
                                clip: true
                                model: ScreenTimeService.topApps

                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                delegate: Rectangle {
                                    required property var modelData
                                    required property int index

                                    readonly property int appLim: ScreenTimeService.appLimitFor(modelData.class)
                                    readonly property bool appOverLimit: appLim > 0 && modelData.seconds >= appLim

                                    width: dailyAppsList.width
                                    height: Variables.scaled(46)
                                    radius: Variables.radius * 0.55
                                    color: appRowMouse.containsMouse ? Variables.uiColor : "transparent"
                                    border.color: appRowMouse.containsMouse ? Variables.iconColor : Variables.borderColor
                                    border.width: 1

                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Behavior on border.color { ColorAnimation { duration: 120 } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Variables.spacing * 0.75
                                        anchors.rightMargin: Variables.spacing * 0.75
                                        spacing: Variables.spacing * 0.75

                                        AppIconBadge {
                                            boxSize: Variables.scaled(30)
                                            iconName: modelData.icon || ""
                                            appName: modelData.name || modelData.class
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: Variables.scaled(3)

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: Variables.spacing * 0.5

                                                Text {
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                    text: modelData.name || modelData.class
                                                    color: Variables.textColor
                                                    font.pixelSize: Variables.fontSize * 0.82
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    visible: appLim > 0
                                                    text: appOverLimit
                                                        ? ("Limit " + ScreenTimeService.formatTime(appLim) + " reached")
                                                        : ("Limit " + ScreenTimeService.formatTime(appLim))
                                                    color: appOverLimit ? Variables.buttonColor : Variables.iconColor
                                                    font.pixelSize: Variables.fontSize * 0.66
                                                    font.weight: Font.Medium
                                                }

                                                Text {
                                                    text: (modelData.percent || 0) + "%"
                                                    color: Variables.textColor
                                                    opacity: 0.6
                                                    font.pixelSize: Variables.fontSize * 0.7
                                                    font.features: ({ "tnum": 1 })
                                                }
                                            }

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: Variables.scaled(5)
                                                radius: height / 2
                                                color: Variables.uiColor

                                                Rectangle {
                                                    height: parent.height
                                                    width: Math.max(parent.height, parent.width * Math.min(1, (modelData.percent || 0) / 100.0))
                                                    radius: parent.radius
                                                    color: appOverLimit ? Variables.buttonColor : Variables.iconColor
                                                    Behavior on width { NumberAnimation { duration: 360; easing.type: Easing.OutQuint } }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            Layout.preferredHeight: Variables.scaled(26)
                                            implicitWidth: durText.implicitWidth + Variables.spacing
                                            radius: height / 2
                                            color: Variables.uiColor
                                            border.color: Variables.borderColor
                                            border.width: 1

                                            Text {
                                                id: durText
                                                anchors.centerIn: parent
                                                text: ScreenTimeService.formatTime(modelData.seconds)
                                                color: Variables.textColor
                                                font.pixelSize: Variables.fontSize * 0.74
                                                font.weight: Font.DemiBold
                                                font.features: ({ "tnum": 1 })
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: appRowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ScreenTimeService.selectApp(modelData.class, modelData.name, modelData.icon)
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: ScreenTimeService.topApps.length === 0
                                text: "No screen time recorded for this day"
                                color: Variables.textColor
                                opacity: 0.5
                                font.pixelSize: Variables.fontSize * 0.85
                            }
                        }
                    }
                }
                }
            }

            Loader {
                id: weeklyLoader
                anchors.fill: parent
                // Content stays alive through the tab fade so exit
                // animations show live content; unloaded otherwise.
                active: viewRoot.activeTab === "weekly" || viewRoot.weeklyFocus > 0.02
                sourceComponent: ColumnLayout {
                anchors.fill: parent
                spacing: Variables.spacing * 0.75
                opacity: viewRoot.weeklyFocus
                visible: opacity > 0.005
                enabled: opacity > 0.6
                scale: 0.96 + (0.04 * viewRoot.weeklyFocus)
                transform: Translate {
                    x: (viewRoot.activeTab === "limits" ? -1 : 1) * Variables.scaled(32) * (1.0 - viewRoot.weeklyFocus)
                }

                // 7x24 Heatmap + Summary Tiles
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Variables.scaled(248)
                    radius: Variables.settingsCardRadius
                    color: Variables.backgroundColorUI
                    border.color: Variables.borderColor
                    border.width: Variables.borderWidth

                    Item {
                        anchors.fill: parent
                        anchors.margins: Variables.spacing

                        ColumnLayout {
                            id: heatmapCol
                            anchors {
                                left: parent.left
                                right: sideTilesCol.left
                                top: parent.top
                                bottom: parent.bottom
                                rightMargin: Variables.spacing
                            }
                            spacing: Variables.scaled(5)

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "WEEKLY HEATMAP"
                                    color: Variables.iconColor
                                    font.pixelSize: Variables.fontSize * 0.66
                                    font.bold: true
                                    font.letterSpacing: 1.2
                                }
                                Text {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 0
                                    Layout.minimumWidth: 0
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideLeft
                                    text: (viewRoot.heatHoverDay >= 0 && viewRoot.heatHoverHour >= 0)
                                        ? (ScreenTimeService.shortDayLabels[viewRoot.heatHoverDay] + "  "
                                           + ScreenTimeService.formatHour(viewRoot.heatHoverHour) + " - "
                                           + ScreenTimeService.formatHour(viewRoot.heatHoverHour + 1) + "  ·  "
                                           + ScreenTimeService.formatTime(
                                               (ScreenTimeService.weekHeatmap[viewRoot.heatHoverDay] && ScreenTimeService.weekHeatmap[viewRoot.heatHoverDay][viewRoot.heatHoverHour]) || 0))
                                        : "Hover grid cells to inspect"
                                    color: Variables.textColor
                                    opacity: (viewRoot.heatHoverDay >= 0) ? 0.95 : 0.55
                                    font.pixelSize: Variables.fontSize * 0.68
                                    font.features: ({ "tnum": 1 })
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: Variables.scaled(8)

                                Column {
                                    id: heatDayCol
                                    Layout.preferredWidth: Variables.scaled(30)
                                    Layout.fillHeight: true
                                    spacing: Variables.scaled(3)

                                    Repeater {
                                        model: 7
                                        delegate: Text {
                                            required property int index
                                            width: heatDayCol.width
                                            height: (heatDayCol.height - Variables.scaled(3) * 6) / 7
                                            text: ScreenTimeService.shortDayLabels[index]
                                            color: viewRoot.heatHoverDay === index ? Variables.iconColor : Variables.textColor
                                            opacity: viewRoot.heatHoverDay === index ? 1.0 : 0.65
                                            font.pixelSize: Variables.fontSize * 0.66
                                            font.weight: Font.DemiBold
                                            verticalAlignment: Text.AlignVCenter
                                            Behavior on color { ColorAnimation { duration: 140 } }
                                        }
                                    }
                                }

                                Item {
                                    id: heatGrid
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    readonly property real gap: Variables.scaled(3)
                                    readonly property real cellW: (width - gap * 23) / 24
                                    readonly property real cellH: (height - gap * 6) / 7

                                    Repeater {
                                        model: 168
                                        delegate: Rectangle {
                                            required property int index
                                            readonly property int dIdx: Math.floor(index / 24)
                                            readonly property int hIdx: index % 24
                                            readonly property real val: {
                                                const row = ScreenTimeService.weekHeatmap[dIdx];
                                                return (row && row[hIdx]) ? Number(row[hIdx]) : 0;
                                            }
                                            readonly property bool hovered: viewRoot.heatHoverDay === dIdx && viewRoot.heatHoverHour === hIdx

                                            x: hIdx * (heatGrid.cellW + heatGrid.gap)
                                            y: dIdx * (heatGrid.cellH + heatGrid.gap)
                                            width: heatGrid.cellW
                                            height: heatGrid.cellH
                                            radius: Math.min(width, height) * 0.3
                                            scale: hovered ? 1.15 : (0.65 + 0.35 * viewRoot.weeklyFocus)
                                            color: {
                                                if (val <= 0) return Variables.uiColor;
                                                const ratio = Math.pow(Math.min(1.0, val / Math.max(ScreenTimeService.maxWeekHour, 1)), 0.6);
                                                return Qt.rgba(Variables.iconColor.r, Variables.iconColor.g, Variables.iconColor.b, 0.22 + 0.78 * ratio);
                                            }
                                            border.color: hovered ? Variables.textColor : "transparent"
                                            border.width: hovered ? 1 : 0

                                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                            Behavior on color { ColorAnimation { duration: 280 } }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        function track(mx, my) {
                                            const h = Math.floor(mx / (heatGrid.cellW + heatGrid.gap));
                                            const d = Math.floor(my / (heatGrid.cellH + heatGrid.gap));
                                            viewRoot.heatHoverHour = (h >= 0 && h < 24) ? h : -1;
                                            viewRoot.heatHoverDay = (d >= 0 && d < 7) ? d : -1;
                                        }
                                        onPositionChanged: m => track(m.x, m.y)
                                        onEntered: track(mouseX, mouseY)
                                        onExited: { viewRoot.heatHoverHour = -1; viewRoot.heatHoverDay = -1; }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Item { Layout.preferredWidth: heatDayCol.width + Variables.scaled(8) }
                                Text { text: "00:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                                Item { Layout.fillWidth: true }
                                Text { text: "06:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                                Item { Layout.fillWidth: true }
                                Text { text: "12:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                                Item { Layout.fillWidth: true }
                                Text { text: "18:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                                Item { Layout.fillWidth: true }
                                Text { text: "23:00"; color: Variables.textColor; opacity: 0.5; font.pixelSize: Variables.fontSize * 0.62 }
                            }
                        }

                        // Side Summary Tiles
                        ColumnLayout {
                            id: sideTilesCol
                            width: Variables.scaled(172)
                            anchors {
                                right: parent.right
                                top: parent.top
                                bottom: parent.bottom
                            }
                            spacing: Variables.spacing * 0.5

                            Repeater {
                                model: [
                                    { label: "DAILY AVERAGE", val: ScreenTimeService.formatTime(ScreenTimeService.averageSeconds) },
                                    { label: "WEEK TOTAL", val: ScreenTimeService.formatTime(ScreenTimeService.weekTotalSeconds) },
                                    { label: "PEAK WINDOW", val: ScreenTimeService.peakUsageStr }
                                ]

                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: Variables.radius * 0.6
                                    color: Variables.uiColor
                                    border.color: Variables.borderColor
                                    border.width: 1

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: Variables.spacing * 0.75
                                        spacing: 2
                                        Text {
                                            text: modelData.label
                                            color: Variables.iconColor
                                            font.pixelSize: Variables.fontSize * 0.62
                                            font.bold: true
                                            font.letterSpacing: 1.0
                                        }
                                        Item { Layout.fillHeight: true }
                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: modelData.val
                                            color: Variables.textColor
                                            font.pixelSize: Variables.fontSize * 0.95
                                            font.bold: true
                                            font.features: ({ "tnum": 1 })
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Weekly Top Apps List
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Variables.settingsCardRadius
                    color: Variables.backgroundColorUI
                    border.color: Variables.borderColor
                    border.width: Variables.borderWidth
                    clip: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Variables.spacing * 0.85
                        spacing: Variables.scaled(6)

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "WEEKLY APP BREAKDOWN"
                                color: Variables.iconColor
                                font.pixelSize: Variables.fontSize * 0.66
                                font.bold: true
                                font.letterSpacing: 1.2
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: ScreenTimeService.weekRange
                                color: Variables.textColor
                                opacity: 0.55
                                font.pixelSize: Variables.fontSize * 0.66
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: weeklyAppsList
                                reuseItems: true
                                anchors.fill: parent
                                spacing: Variables.scaled(6)
                                clip: true
                                model: ScreenTimeService.weekApps

                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                delegate: Rectangle {
                                    required property var modelData
                                    width: weeklyAppsList.width
                                    height: Variables.scaled(42)
                                    radius: Variables.radius * 0.55
                                    color: wkAppMouse.containsMouse ? Variables.uiColor : "transparent"
                                    border.color: wkAppMouse.containsMouse ? Variables.iconColor : Variables.borderColor
                                    border.width: 1

                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Behavior on border.color { ColorAnimation { duration: 120 } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Variables.spacing * 0.75
                                        anchors.rightMargin: Variables.spacing * 0.75
                                        spacing: Variables.spacing * 0.75

                                        AppIconBadge {
                                            boxSize: Variables.scaled(28)
                                            iconName: modelData.icon || ""
                                            appName: modelData.name || modelData.class
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: modelData.name || modelData.class
                                            color: Variables.textColor
                                            font.pixelSize: Variables.fontSize * 0.8
                                            font.weight: Font.DemiBold
                                        }

                                        Text {
                                            text: (modelData.percent || 0) + "%"
                                            color: Variables.textColor
                                            opacity: 0.6
                                            font.pixelSize: Variables.fontSize * 0.7
                                            font.features: ({ "tnum": 1 })
                                        }

                                        Rectangle {
                                            Layout.preferredHeight: Variables.scaled(24)
                                            implicitWidth: wkDur.implicitWidth + Variables.spacing
                                            radius: height / 2
                                            color: Variables.uiColor
                                            border.color: Variables.borderColor
                                            border.width: 1

                                            Text {
                                                id: wkDur
                                                anchors.centerIn: parent
                                                text: ScreenTimeService.formatTime(modelData.seconds)
                                                color: Variables.textColor
                                                font.pixelSize: Variables.fontSize * 0.72
                                                font.weight: Font.DemiBold
                                                font.features: ({ "tnum": 1 })
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: wkAppMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ScreenTimeService.selectApp(modelData.class, modelData.name, modelData.icon);
                                            viewRoot.activeTab = "daily";
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: ScreenTimeService.weekApps.length === 0
                                text: "No screen time recorded for this week"
                                color: Variables.textColor
                                opacity: 0.5
                                font.pixelSize: Variables.fontSize * 0.85
                            }
                        }
                    }
                }
                }
            }

            Loader {
                id: limitsLoader
                anchors.fill: parent
                // Content stays alive through the tab fade so exit
                // animations show live content; unloaded otherwise.
                active: viewRoot.activeTab === "limits" || viewRoot.limitsFocus > 0.02
                sourceComponent: Flickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: limitsCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                opacity: viewRoot.limitsFocus * (1.0 - 0.75 * viewRoot.pickerFocus)
                visible: opacity > 0.005
                enabled: viewRoot.limitsFocus > 0.6 && viewRoot.pickerFocus < 0.2
                scale: (0.96 + 0.04 * viewRoot.limitsFocus) * (1.0 - 0.03 * viewRoot.pickerFocus)
                transform: Translate { x: Variables.scaled(32) * (1.0 - viewRoot.limitsFocus) }

                ColumnLayout {
                    id: limitsCol
                    width: parent.width
                    spacing: Variables.spacing * 0.75

                    // Quick Toggles Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Variables.spacing * 0.75

                        Repeater {
                            model: [
                                { key: "screenTimeEnabled", label: "Track Focus", desc: "Run background tracker" },
                                { key: "screenTimeBarIndicator", label: "Bar Pill", desc: "Show live total in bar" },
                                { key: "screenTimeNotifyOnLimit", label: "Limit Alerts", desc: "Notify when limits hit" }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool checked: Boolean(Variables[modelData.key])
                                Layout.fillWidth: true
                                Layout.preferredHeight: Variables.scaled(60)
                                radius: Variables.settingsCardRadius
                                color: Variables.backgroundColorUI
                                border.color: toggleCardMouse.containsMouse ? Variables.iconColor : Variables.borderColor
                                border.width: Variables.borderWidth

                                Behavior on border.color { ColorAnimation { duration: 140 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Variables.spacing
                                    anchors.rightMargin: Variables.spacing
                                    spacing: Variables.spacing * 0.6

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            text: modelData.label
                                            color: Variables.textColor
                                            font.pixelSize: Variables.fontSize * 0.8
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: modelData.desc
                                            color: Variables.textColor
                                            opacity: 0.6
                                            font.pixelSize: Variables.fontSize * 0.66
                                        }
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: Variables.scaled(40)
                                        Layout.preferredHeight: Variables.scaled(22)
                                        radius: height / 2
                                        color: checked ? Variables.iconColor : Variables.uiColor
                                        border.color: checked ? Variables.iconColor : Variables.borderColor
                                        border.width: 1

                                        Behavior on color { ColorAnimation { duration: 140 } }

                                        Rectangle {
                                            width: parent.height - 6
                                            height: width
                                            radius: width / 2
                                            y: 3
                                            x: checked ? parent.width - width - 3 : 3
                                            color: checked ? Variables.uiColor : Variables.textColor
                                            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: toggleCardMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Variables[modelData.key] = !Variables[modelData.key]
                                }
                            }
                        }
                    }

                    // Overall Daily Limit Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Variables.scaled(68)
                        radius: Variables.settingsCardRadius
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Variables.spacing
                            spacing: Variables.spacing

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: "Overall Daily Limit"
                                    color: Variables.textColor
                                    font.pixelSize: Variables.fontSize * 0.85
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: "Daily budget across all tracked applications"
                                    color: Variables.textColor
                                    opacity: 0.6
                                    font.pixelSize: Variables.fontSize * 0.68
                                }
                            }

                            LimitStepper {
                                secondsValue: ScreenTimeService.overallLimitSeconds
                                onAdjusted: next => ScreenTimeService.setOverallLimit(next)
                            }
                        }
                    }

                    // Per-App Limits Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: appLimitsCol.implicitHeight + Variables.spacing * 2
                        radius: Variables.settingsCardRadius
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        Behavior on implicitHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                        ColumnLayout {
                            id: appLimitsCol
                            anchors.fill: parent
                            anchors.margins: Variables.spacing
                            spacing: Variables.spacing * 0.6

                            RowLayout {
                                Layout.fillWidth: true
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: "Per-App Limits"
                                        color: Variables.textColor
                                        font.pixelSize: Variables.fontSize * 0.85
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: "Set daily limits for specific apps"
                                        color: Variables.textColor
                                        opacity: 0.6
                                        font.pixelSize: Variables.fontSize * 0.68
                                    }
                                }

                                CircleBtn {
                                    glyph: "+"
                                    activeHighlight: true
                                    onClicked: viewRoot.openPicker("limit")
                                }
                            }

                            Text {
                                visible: viewRoot.limitedClasses.length === 0
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                topPadding: Variables.spacing * 0.5
                                bottomPadding: Variables.spacing * 0.5
                                text: "No per-app limits set"
                                color: Variables.textColor
                                opacity: 0.5
                                font.pixelSize: Variables.fontSize * 0.76
                            }

                            Repeater {
                                model: viewRoot.limitedClasses

                                delegate: Rectangle {
                                    required property string modelData
                                    readonly property var info: ScreenTimeService.appInfo(modelData)

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Variables.scaled(44)
                                    radius: Variables.radius * 0.55
                                    color: Variables.uiColor
                                    border.color: Variables.borderColor
                                    border.width: 1

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Variables.spacing * 0.75
                                        anchors.rightMargin: Variables.spacing * 0.75
                                        spacing: Variables.spacing * 0.65

                                        AppIconBadge {
                                            boxSize: Variables.scaled(28)
                                            iconName: info.icon || ""
                                            appName: info.name || modelData
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: info.name || modelData
                                            color: Variables.textColor
                                            font.pixelSize: Variables.fontSize * 0.8
                                            font.weight: Font.DemiBold
                                        }

                                        LimitStepper {
                                            minSeconds: 300
                                            secondsValue: ScreenTimeService.appLimitFor(modelData)
                                            onAdjusted: next => ScreenTimeService.setAppLimit(modelData, next)
                                        }

                                        CircleBtn {
                                            btnSize: Variables.scaled(28)
                                            glyph: "✕"
                                            onClicked: ScreenTimeService.setAppLimit(modelData, 0)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Excluded Apps Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: excludedCol.implicitHeight + Variables.spacing * 2
                        radius: Variables.settingsCardRadius
                        color: Variables.backgroundColorUI
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        Behavior on implicitHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                        ColumnLayout {
                            id: excludedCol
                            anchors.fill: parent
                            anchors.margins: Variables.spacing
                            spacing: Variables.spacing * 0.6

                            RowLayout {
                                Layout.fillWidth: true
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: "Excluded Apps"
                                        color: Variables.textColor
                                        font.pixelSize: Variables.fontSize * 0.85
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: "Apps ignored by the focus tracker"
                                        color: Variables.textColor
                                        opacity: 0.6
                                        font.pixelSize: Variables.fontSize * 0.68
                                    }
                                }

                                CircleBtn {
                                    glyph: "+"
                                    activeHighlight: true
                                    onClicked: viewRoot.openPicker("exclude")
                                }
                            }

                            Text {
                                visible: ScreenTimeService.excludedApps.length === 0
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                topPadding: Variables.spacing * 0.5
                                bottomPadding: Variables.spacing * 0.5
                                text: "No excluded apps"
                                color: Variables.textColor
                                opacity: 0.5
                                font.pixelSize: Variables.fontSize * 0.76
                            }

                            Repeater {
                                model: ScreenTimeService.excludedApps

                                delegate: Rectangle {
                                    required property string modelData
                                    readonly property var info: ScreenTimeService.appInfo(modelData)

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Variables.scaled(44)
                                    radius: Variables.radius * 0.55
                                    color: Variables.uiColor
                                    border.color: Variables.borderColor
                                    border.width: 1

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Variables.spacing * 0.75
                                        anchors.rightMargin: Variables.spacing * 0.75
                                        spacing: Variables.spacing * 0.65

                                        AppIconBadge {
                                            boxSize: Variables.scaled(28)
                                            iconName: info.icon || ""
                                            appName: info.name || modelData
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: info.name || modelData
                                            color: Variables.textColor
                                            font.pixelSize: Variables.fontSize * 0.8
                                            font.weight: Font.DemiBold
                                        }

                                        CircleBtn {
                                            btnSize: Variables.scaled(28)
                                            glyph: "✕"
                                            onClicked: ScreenTimeService.setAppExcluded(modelData, false)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                }
            }

            Loader {
                id: pickerLoader
                anchors.fill: parent
                // Content stays alive through the tab fade so exit
                // animations show live content; unloaded otherwise.
                active: viewRoot.appPickerMode !== "" || viewRoot.pickerFocus > 0.02
                sourceComponent: Rectangle {
                readonly property alias pickerField: pickerInput
                anchors.fill: parent
                radius: Variables.settingsCardRadius
                color: Variables.backgroundColorUI
                border.color: Variables.iconColor
                border.width: Variables.borderWidth

                opacity: viewRoot.pickerFocus
                visible: opacity > 0.005
                enabled: viewRoot.pickerFocus > 0.6
                scale: 0.95 + (0.05 * viewRoot.pickerFocus)
                transform: Translate { y: Variables.scaled(20) * (1.0 - viewRoot.pickerFocus) }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Variables.spacing
                    spacing: Variables.spacing * 0.75

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Variables.spacing * 0.75

                        Text {
                            Layout.fillWidth: true
                            text: viewRoot.appPickerMode === "limit"
                                ? "Add App Limit (defaults to 1h)"
                                : "Exclude App from Tracking"
                            color: Variables.textColor
                            font.pixelSize: Variables.fontSize * 0.9
                            font.bold: true
                        }

                        CircleBtn {
                            glyph: "✕"
                            onClicked: viewRoot.closePicker()
                        }
                    }

                    AnimatedInput {
                        id: pickerInput
                        Layout.fillWidth: true
                        Layout.preferredHeight: Variables.scaled(42)
                        bgColor: Variables.uiColor
                        textColor: Variables.textColor
                        placeholderColor: Qt.rgba(Variables.textColor.r, Variables.textColor.g, Variables.textColor.b, 0.45)
                        caretColor: Variables.iconColor
                        cornerRadius: Variables.radius * 0.6
                        fontPixelSize: Variables.fontSize * 0.85
                        placeholderText: "Search apps by name or class..."
                        onTextEdited: newText => viewRoot.pickerQuery = newText
                        inputItem.Keys.onEscapePressed: viewRoot.closePicker()
                    }

                    ListView {
                        id: pickerList
                        reuseItems: true
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Variables.scaled(5)
                        clip: true
                        model: viewRoot.filteredPickerApps

                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            required property var modelData
                            width: pickerList.width
                            height: Variables.scaled(42)
                            radius: Variables.radius * 0.5
                            color: pickMouse.containsMouse ? Variables.iconColor : Variables.uiColor
                            border.color: Variables.borderColor
                            border.width: 1

                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Variables.spacing * 0.75
                                anchors.rightMargin: Variables.spacing * 0.75
                                spacing: Variables.spacing * 0.65

                                AppIconBadge {
                                    boxSize: Variables.scaled(26)
                                    iconName: modelData.icon || ""
                                    appName: modelData.name || modelData.class
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: modelData.name || modelData.class
                                    color: pickMouse.containsMouse ? Variables.uiColor : Variables.textColor
                                    font.pixelSize: Variables.fontSize * 0.8
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    text: modelData.class
                                    color: pickMouse.containsMouse ? Variables.uiColor : Variables.textColor
                                    opacity: 0.55
                                    font.pixelSize: Variables.fontSize * 0.68
                                }
                            }

                            MouseArea {
                                id: pickMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: viewRoot.applyPickedApp(modelData.class)
                            }
                        }
                    }
                }
                }
            }
        }
    }
}
