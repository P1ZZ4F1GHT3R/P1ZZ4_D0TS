pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../"

Item {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || "/tmp"
    readonly property string scriptPath: homeDir + "/.config/scripts/system/screentime.py"
    readonly property string stateDir: {
        const xdg = Quickshell.env("XDG_STATE_HOME");
        return (xdg && xdg.length > 0 ? xdg : (homeDir + "/.local/state")) + "/quickshell/focustime";
    }
    readonly property string runDir: {
        const rt = Quickshell.env("XDG_RUNTIME_DIR");
        return (rt && rt.length > 0 ? rt : "/tmp") + "/quickshell/focustime";
    }
    readonly property string stateFilePath: runDir + "/focustime_state.json"
    readonly property string lockMarkerPath: runDir + "/locked"
    readonly property string configFilePath: stateDir + "/config.json"

    // Always-today live summary (for Bar pill & ControlCenter card)
    property int liveTotalSeconds: 0
    property int liveAverageSeconds: 0
    property int liveYesterdaySeconds: 0
    property string liveCurrentApp: ""
    property var liveTopApps: []
    property var liveWeekData: []
    property string _lastLiveRaw: ""

    // Popup / detailed view state (for ScreenTimePopup)
    property var selectedDate: new Date()
    property string todayIso: isoDate(new Date())
    readonly property string selectedDateIso: isoDate(selectedDate)
    readonly property bool isTodaySelected: selectedDateIso === todayIso

    property string selectedAppClass: ""
    property string selectedAppName: ""
    property string selectedAppIcon: ""

    property int totalSeconds: 0
    property int averageSeconds: 0
    property int yesterdaySeconds: 0
    property int weekTotalSeconds: 0
    property string weekRange: ""
    property string currentApp: ""
    property var topApps: []
    property var weekApps: []
    property var allKnownApps: []
    property var weekData: []
    property real maxWeekTotal: 1
    property var monthData: []
    property var hourlyData: new Array(48).fill(0)
    property real maxHourlyTotal: 1
    property var weekHeatmap: [[], [], [], [], [], [], []]
    property real maxWeekHour: 1
    property string peakHourToday: "N/A"
    property string peakUsageStr: "N/A"
    property bool loading: false

    // Settings parsed from Variables JSON
    readonly property var appLimits: {
        try {
            const parsed = JSON.parse(Variables.screenTimeAppLimitsJson || "{}");
            return (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : ({});
        } catch (e) {
            return ({});
        }
    }

    readonly property var excludedApps: {
        try {
            const parsed = JSON.parse(Variables.screenTimeExcludedAppsJson || "[]");
            return Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            return [];
        }
    }

    readonly property int overallLimitSeconds: Math.max(0, Variables.screenTimeDailyLimit || 0)
    readonly property int selectedAppLimitSeconds: selectedAppClass !== "" ? (Number(appLimits[selectedAppClass]) || 0) : 0
    readonly property int activeLimitSeconds: selectedAppClass !== "" ? selectedAppLimitSeconds : overallLimitSeconds

    readonly property real liveProgressRatio: {
        if (overallLimitSeconds > 0) return liveTotalSeconds / overallLimitSeconds;
        return liveAverageSeconds > 0 ? liveTotalSeconds / liveAverageSeconds : 0;
    }
    readonly property real liveClampedProgress: Math.max(0, Math.min(1, isNaN(liveProgressRatio) ? 0 : liveProgressRatio))

    readonly property var shortDayLabels: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    function isoDate(d) {
        const z = d.getTimezoneOffset() * 60000;
        return (new Date(d.getTime() - z)).toISOString().slice(0, 10);
    }

    function fancyDate(d) {
        const iso = isoDate(d);
        if (iso === todayIso) return "Today";
        const yest = new Date();
        yest.setDate(yest.getDate() - 1);
        if (iso === isoDate(yest)) return "Yesterday";
        return monthNames[d.getMonth()].slice(0, 3) + " " + d.getDate();
    }

    function formatTime(secs) {
        const s = Math.max(0, Math.floor(Number(secs) || 0));
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        if (h > 0) return h + "h " + m + "m";
        if (m > 0) return m + "m";
        return s > 0 ? (s + "s") : "0m";
    }

    function formatTimePadded(secs) {
        const s = Math.max(0, Math.floor(Number(secs) || 0));
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        if (h > 0) return h + "h " + String(m).padStart(2, "0") + "m";
        return m + "m";
    }

    function formatHour(hour) {
        const h = ((hour % 24) + 24) % 24;
        return String(h).padStart(2, "0") + ":00";
    }

    function formatSlot(slotIdx) {
        const h = Math.floor(slotIdx / 2) % 24;
        const m = (slotIdx % 2) * 30;
        const nextH = (m === 30) ? ((h + 1) % 24) : h;
        const nextM = (m === 30) ? 0 : 30;
        return String(h).padStart(2, "0") + ":" + String(m).padStart(2, "0")
            + " - " + String(nextH).padStart(2, "0") + ":" + String(nextM).padStart(2, "0");
    }

    function resolveApp(appClass, fallbackName) {
        if (!appClass) return { class: "", name: fallbackName || "", icon: "" };
        const entry = DesktopEntries.heuristicLookup(appClass);
        if (entry) {
            return {
                class: appClass,
                name: entry.name || fallbackName || appClass,
                icon: entry.icon || ""
            };
        }
        return { class: appClass, name: fallbackName || appClass, icon: "" };
    }

    function iconSource(iconName) {
        if (!iconName) return "";
        if (iconName.startsWith("/")) return "file://" + iconName;
        return Quickshell.iconPath(iconName, "");
    }

    function enrichApps(list) {
        if (!Array.isArray(list)) return [];
        return list.map(a => {
            const r = root.resolveApp(a.class, a.name);
            return {
                class: a.class || "",
                name: r.name,
                icon: r.icon,
                seconds: Number(a.seconds) || 0,
                percent: Number(a.percent) || 0
            };
        });
    }

    function appInfo(appClass) {
        for (let i = 0; i < allKnownApps.length; i++) {
            if (allKnownApps[i].class === appClass)
                return allKnownApps[i];
        }
        return resolveApp(appClass, appClass);
    }

    function installedAppList() {
        const seen = {};
        const list = [];
        function add(cls, name, icon, sub) {
            const key = String(cls || "").toLowerCase();
            if (!cls || seen[key]) return;
            seen[key] = true;
            list.push({ class: cls, name: name || cls, icon: icon || "", comment: sub || cls });
        }
        for (let i = 0; i < allKnownApps.length; i++) {
            const a = allKnownApps[i];
            add(a.class, a.name, a.icon, a.class);
        }
        if (typeof DesktopEntries !== "undefined" && DesktopEntries.applications && DesktopEntries.applications.values) {
            const entries = DesktopEntries.applications.values;
            for (let i = 0; i < entries.length; i++) {
                const e = entries[i];
                if (e.noDisplay) continue;
                const cls = e.startupClass || String(e.id || "").replace(/\.desktop$/, "");
                add(cls, e.name, e.icon, e.comment || cls);
            }
        }
        list.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
        return list;
    }

    function setOverallLimit(seconds) {
        const clamped = Math.max(0, Math.round(seconds));
        if (clamped !== Variables.screenTimeDailyLimit) {
            Variables.screenTimeDailyLimit = clamped;
        }
    }

    function setAppLimit(appClass, seconds) {
        const next = Object.assign({}, appLimits);
        if (seconds > 0) next[appClass] = Math.round(seconds);
        else delete next[appClass];
        Variables.screenTimeAppLimitsJson = JSON.stringify(next);
    }

    function setAppExcluded(appClass, excluded) {
        const key = String(appClass).toLowerCase();
        const next = excludedApps.filter(c => String(c).toLowerCase() !== key);
        if (excluded) next.push(appClass);
        Variables.screenTimeExcludedAppsJson = JSON.stringify(next);
    }

    function isAppExcluded(appClass) {
        const key = String(appClass).toLowerCase();
        return excludedApps.some(c => String(c).toLowerCase() === key);
    }

    function appLimitFor(appClass) {
        if (!appClass) return 0;
        if (appLimits[appClass] !== undefined) return Number(appLimits[appClass]) || 0;
        const key = String(appClass).toLowerCase();
        for (const k in appLimits) {
            if (k.toLowerCase() === key) return Number(appLimits[k]) || 0;
        }
        return 0;
    }

    function changeDay(offsetDays) {
        const d = new Date(selectedDate);
        d.setDate(d.getDate() + offsetDays);
        const today = new Date();
        if (isoDate(d) > isoDate(today)) return;
        selectedDate = d;
        refreshStats();
    }

    function changeToDate(isoStr) {
        if (!isoStr || isoStr === selectedDateIso) return;
        if (isoStr > todayIso) return;
        const parts = String(isoStr).split("-");
        if (parts.length !== 3) return;
        selectedDate = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10));
        refreshStats();
    }

    function goToToday() {
        selectedDate = new Date();
        refreshStats();
    }

    function selectApp(appClass, name, icon) {
        selectedAppClass = appClass || "";
        selectedAppName = name || appClass || "";
        selectedAppIcon = icon || "";
        refreshStats();
    }

    function clearSelectedApp() {
        selectedAppClass = "";
        selectedAppName = "";
        selectedAppIcon = "";
        refreshStats();
    }

    function applyLiveData(raw) {
        const trimmed = raw ? raw.trim() : "";
        if (!trimmed || trimmed === _lastLiveRaw) return;
        let data;
        try {
            data = JSON.parse(trimmed);
        } catch (e) {
            return;
        }
        if (!data) return;
        todayIso = isoDate(new Date());
        if (data.selected_date !== todayIso) return;

        _lastLiveRaw = trimmed;
        liveTotalSeconds = Number(data.total) || 0;
        liveAverageSeconds = Number(data.average) || 0;
        liveYesterdaySeconds = Number(data.yesterday) || 0;
        liveCurrentApp = data.current ? String(data.current) : "";
        liveTopApps = enrichApps(data.apps);
        liveWeekData = Array.isArray(data.week) ? data.week : [];

        if (isTodaySelected && selectedAppClass === "") {
            applyDetailedData(data);
        }
    }

    function applyDetailedData(data) {
        if (!data) return;
        totalSeconds = Number(data.total) || 0;
        averageSeconds = Number(data.average) || 0;
        yesterdaySeconds = Number(data.yesterday) || 0;
        weekRange = data.week_range ? String(data.week_range) : "";
        currentApp = data.current ? String(data.current) : "";
        topApps = enrichApps(data.apps);
        weekApps = enrichApps(data.week_apps);
        allKnownApps = enrichApps(data.all_known_apps);
        peakUsageStr = data.peak_usage_str ? String(data.peak_usage_str) : "N/A";

        const wkList = Array.isArray(data.week) ? data.week : [];
        let wkMax = 1;
        let wkSum = 0;
        for (let i = 0; i < wkList.length; i++) {
            const t = Number(wkList[i].total) || 0;
            wkSum += t;
            if (t > wkMax) wkMax = t;
        }
        weekData = wkList;
        maxWeekTotal = wkMax;
        weekTotalSeconds = wkSum;

        monthData = Array.isArray(data.month) ? data.month : [];

        const hrList = Array.isArray(data.hourly) ? data.hourly : new Array(48).fill(0);
        let hrMax = 1;
        for (let i = 0; i < hrList.length; i++) {
            const v = Number(hrList[i]) || 0;
            if (v > hrMax) hrMax = v;
        }
        hourlyData = hrList;
        maxHourlyTotal = hrMax;

        let bestHour = -1;
        let bestVal = 0;
        for (let h = 0; h < 24; h++) {
            const v = (Number(hrList[h * 2]) || 0) + (Number(hrList[h * 2 + 1]) || 0);
            if (v > bestVal) {
                bestVal = v;
                bestHour = h;
            }
        }
        peakHourToday = bestHour >= 0 ? (formatHour(bestHour) + " - " + formatHour(bestHour + 1)) : "N/A";

        const hm = Array.isArray(data.week_heatmap) ? data.week_heatmap : [[], [], [], [], [], [], []];
        let mwh = 1;
        for (let i = 0; i < hm.length; i++) {
            if (!Array.isArray(hm[i])) continue;
            for (let j = 0; j < hm[i].length; j++) {
                const v = Number(hm[i][j]) || 0;
                if (v > mwh) mwh = v;
            }
        }
        weekHeatmap = hm;
        maxWeekHour = mwh;
    }

    function refreshStats() {
        todayIso = isoDate(new Date());
        if (isTodaySelected && selectedAppClass === "") {
            _lastLiveRaw = "";
            liveFile.reload();
            return;
        }
        const cmd = ["python3", scriptPath, "stats", selectedDateIso, "--db-dir", stateDir];
        if (selectedAppClass !== "") {
            cmd.push("--app", selectedAppClass);
        }
        loading = true;
        statsProc.command = cmd;
        statsProc.running = true;
    }

    function syncConfig() {
        const cfg = JSON.stringify({
            overallDailyLimit: overallLimitSeconds,
            appLimits: appLimits,
            excludedApps: excludedApps,
            notifyOnLimit: Variables.screenTimeNotifyOnLimit
        });
        configWriter.command = [
            "python3", "-c",
            "import pathlib, sys; p = pathlib.Path(sys.argv[1]); p.parent.mkdir(parents=True, exist_ok=True); t = p.with_suffix('.tmp'); t.write_text(sys.argv[2]); t.replace(p)",
            configFilePath, cfg
        ];
        configWriter.running = true;
    }

    function syncLockState() {
        if (Variables.lockScreen) {
            lockSyncProc.command = [
                "python3", "-c",
                "import pathlib, sys; p = pathlib.Path(sys.argv[1]); p.parent.mkdir(parents=True, exist_ok=True); p.touch()",
                lockMarkerPath
            ];
        } else {
            lockSyncProc.command = ["rm", "-f", lockMarkerPath];
        }
        lockSyncProc.running = true;
    }

    // Background tracking daemon
    Process {
        id: trackerDaemon
        command: ["python3", root.scriptPath, "track", "--db-dir", root.stateDir, "--run-dir", root.runDir]
        running: Variables.screenTimeEnabled
        onExited: (exitCode, exitStatus) => {
            if (Variables.screenTimeEnabled) {
                daemonRestartTimer.restart();
            }
        }
    }

    Timer {
        id: daemonRestartTimer
        interval: 3000
        repeat: false
        onTriggered: {
            if (Variables.screenTimeEnabled && !trackerDaemon.running) {
                trackerDaemon.running = true;
            }
        }
    }

    Process { id: configWriter }
    Process { id: lockSyncProc }

    Process {
        id: statsProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                const raw = this.text ? this.text.trim() : "";
                if (!raw) return;
                try {
                    const data = JSON.parse(raw);
                    root.applyDetailedData(data);
                } catch (e) {}
            }
        }
    }

    FileView {
        id: liveFile
        path: root.stateFilePath
        printErrors: false
        onLoaded: root.applyLiveData(liveFile.text())
    }

    Timer {
        interval: (Variables.screenTimeOpen || Variables.controlCenter || Variables.settingsOpen) ? 1000 : 5000
        repeat: true
        running: Variables.screenTimeEnabled && !Variables.lockScreen
        triggeredOnStart: true
        onTriggered: {
            liveFile.reload();
            if ((Variables.screenTimeOpen || Variables.settingsOpen) && (root.selectedAppClass !== "" || !root.isTodaySelected)) {
                if (root.isTodaySelected && !statsProc.running) {
                    root.refreshStats();
                }
            }
        }
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() {
            root._lastLiveRaw = "";
            liveFile.reload();
        }
    }

    Connections {
        target: Variables
        function onLockScreenChanged() { root.syncLockState(); }
        function onScreenTimeDailyLimitChanged() { root.syncConfig(); }
        function onScreenTimeAppLimitsJsonChanged() { root.syncConfig(); }
        function onScreenTimeExcludedAppsJsonChanged() { root.syncConfig(); }
        function onScreenTimeNotifyOnLimitChanged() { root.syncConfig(); }
        function onScreenTimeOpenChanged() {
            if (Variables.screenTimeOpen) {
                root.todayIso = root.isoDate(new Date());
                root.refreshStats();
            }
        }
        function onControlCenterChanged() {
            if (Variables.controlCenter) {
                root._lastLiveRaw = "";
                liveFile.reload();
            }
        }
    }

    Component.onCompleted: {
        syncConfig();
        syncLockState();
        liveFile.reload();
    }
}
