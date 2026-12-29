pragma Singleton
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import "./"

QtObject {
    id: root

    // The original layout was designed for a 2560x1440 monitor.
    readonly property int referenceScreenWidth: 2560
    readonly property int referenceScreenHeight: 1440
    property var monitor: null
    readonly property real uiScale: monitor && monitor.width > 0 && monitor.height > 0
        ? Math.min(monitor.width / referenceScreenWidth, monitor.height / referenceScreenHeight)
        : 1.0

    function scaled(value) {
        return Math.round(value * uiScale)
    }

    readonly property int radius: scaled(24)
    readonly property int height: scaled(24)
    readonly property int width: scaled(64)
    readonly property int leftMargin: rightMargin * 1.5
    readonly property int rightMargin: scaled(12)
    readonly property int topMargin: scaled(4)
    readonly property int fontSize: scaled(18)
    readonly property int spacing: scaled(12)
    readonly property int exclusiveZoneTop: scaled(36)
    readonly property int circleHeight: fontSize * (1 + 1/3)
    readonly property int circleWidth: circleHeight
    readonly property int circleRadius: circleHeight / 2
    readonly property int borderWidth: scaled(2)
    readonly property int frameBorderWidth: borderWidth * 4
    readonly property int systemPoll: 5000
    readonly property int profilePoll: 30000
    readonly property int brightnessPoll: 2000
    readonly property int imgHeight: scaled(24)
    readonly property int imgWidth: imgHeight
    readonly property int imgRadius: scaled(8)
    readonly property int toggleSize: scaled(64)
    readonly property int userWidth: scaled(368)
    readonly property int userHeight: scaled(64)
    readonly property int notificationTraySize: scaled(368)
    readonly property int pomodoroWidth: scaled(216)
    readonly property int pomodoroHeight: scaled(256)
    readonly property int volumeWidth: scaled(64)
    readonly property int volumeHeight: scaled(256)
    readonly property int sliderTrackWidth: scaled(6)
    readonly property int sliderTrackHeight: scaled(200)
    readonly property int sliderHandleSize: scaled(16)
    readonly property int sliderButtonSize: scaled(32)
    readonly property int wallpaperPickerWidth: scaled(800)
    readonly property int wallpaperPickerHeight: scaled(250)
    readonly property int wallpaperItemOffset: scaled(70)
    readonly property int wallpaperCardWidth: scaled(300)
    readonly property int wallpaperCardInset: scaled(30)
    readonly property int wallpaperCardMargin: scaled(3)
    readonly property int musicArtSize: scaled(128)
    readonly property int musicBlurMax: scaled(64)
    readonly property int visualizerGap: scaled(2)
    readonly property int visualizerMinHeight: scaled(2)
    readonly property int mprisVisualizerMinHeight: scaled(8)
    readonly property int controlCenterClosedWidth: scaled(12)
    readonly property int controlCenterClosedHeight: scaled(300)
    readonly property int controlCenterButtonWidth: scaled(368)
    readonly property int controlCenterButtonHeight: scaled(64)
    readonly property int barControlCenterWidth: scaled(500)
    readonly property int lockscreenBlurMax: 64
    readonly property int lockscreenClockOffset: scaled(-100)
    readonly property int notificationActionMargin: scaled(8)
    readonly property int animationTypeUI: Easing.OutBack
    readonly property int animationDurationUI: 600
    readonly property int barRadius: scaled(4)
    readonly property int fadeAnimation: 300
    readonly property int bouncingAnimationUI: Easing.OutElastic
    readonly property int bouncingDurationUI: animationDurationUI * 4.8
    readonly property int pauseDuration: 150
    readonly property int exclusiveZoneSide: 0
    readonly property int launcherWidth: scaled(666)
    readonly property int launcherSearchHeight: scaled(64)
    readonly property int launcherExpandedHeight: scaled(400)
    readonly property int clipboardExtraWidth: scaled(220)
    readonly property int screenTimePopupWidth: scaled(880)
    readonly property int screenTimePopupHeight: scaled(560)
    readonly property var shadowBlur: 1.0

    // Settings Mode layout & transition tokens
    readonly property int settingsWidth: scaled(1500)
    readonly property int settingsHeight: scaled(1000)
    readonly property int settingsCanvasInset: scaled(20)
    readonly property int settingsLauncherReserve: launcherSearchHeight + spacing * 2
    readonly property int settingsHeaderWidth: scaled(480)
    readonly property int settingsHeaderHeight: scaled(48)
    readonly property int settingsCloseButtonSize: scaled(28)
    readonly property int settingsNavWidth: scaled(224)
    readonly property int settingsContentMaxWidth: scaled(1120)
    readonly property int settingsTransitionOffset: scaled(36)
    readonly property int settingsContentEnterDelay: 70
    readonly property real settingsScrimOpacity: 0.42
    readonly property int settingsSidebarWidth: scaled(192)
    readonly property int settingsSidebarItemSpacing: 0
    readonly property int settingsSidebarHeaderMargin: scaled(6)
    readonly property int settingsBrandIconSize: scaled(30)
    readonly property int settingsBrandGap: scaled(9)
    readonly property int settingsCategoryHeight: scaled(48)
    readonly property int settingsCategoryRadius: scaled(14)
    readonly property int settingsCategoryLeftPadding: scaled(12)
    readonly property int settingsCategoryRightPadding: scaled(10)
    readonly property int settingsCategoryIndicatorSize: scaled(5)
    readonly property int settingsListSpacing: scaled(8)
    readonly property int settingsListMargin: scaled(2)
    readonly property int settingsCardHeight: scaled(96)
    readonly property int settingsCardRadius: scaled(16)
    readonly property int settingsCardPadding: scaled(12)
    readonly property int settingsResetButtonSize: scaled(26)
    readonly property int settingsResetButtonMargin: scaled(10)
    readonly property int settingsPresetManagerHeight: scaled(210)
    readonly property int settingsPresetFieldHeight: scaled(32)
    readonly property int settingsPresetNameWidth: scaled(112)
    readonly property int settingsPresetSaveWidth: scaled(52)
    readonly property int settingsPresetDeleteSize: scaled(32)
    readonly property int settingsPresetListRowHeight: scaled(30)
    readonly property int settingsProfilePictureHeight: scaled(88)
    readonly property int settingsProfilePictureSize: scaled(72)
    readonly property int settingsConnectivityHeight: scaled(476)
    readonly property int settingsConnectivityListHeight: scaled(94)
    readonly property int settingsActivationHeight: scaled(360)
    readonly property int settingsActivationProgressHeight: scaled(8)
    readonly property int settingsActivationButtonHeight: scaled(36)
    readonly property int settingsActivationButtonWidth: scaled(188)
    readonly property int settingsScrollbarWidth: scaled(5)
    readonly property int settingsControlHeight: scaled(56)
    readonly property int settingsSliderControlHeight: scaled(60)
    readonly property int settingsControlLabelWidth: scaled(178)
    readonly property int settingsControlLabelMaxWidth: scaled(210)
    readonly property int settingsControlTextSpacing: scaled(2)
    readonly property int settingsFieldHeight: scaled(34)
    readonly property int settingsFieldHorizontalPadding: scaled(10)
    readonly property int settingsInputRadius: scaled(10)
    readonly property int settingsControlGap: scaled(8)
    readonly property int settingsValueFieldWidth: scaled(60)
    readonly property int settingsValueFieldHeight: scaled(28)
    readonly property int settingsValueSuffixWidth: scaled(42)
    readonly property int settingsSliderValueGroupWidth: scaled(104)
    readonly property int settingsChoiceTextRightPadding: scaled(28)
    readonly property int settingsChoicePopupOffset: scaled(4)
    readonly property int settingsChoicePopupPadding: scaled(2)
    readonly property int settingsToggleControlHeight: scaled(52)
    readonly property int settingsToggleTrackWidth: scaled(48)
    readonly property int settingsToggleTrackHeight: scaled(26)
    readonly property int settingsToggleHandleInset: scaled(3)
    readonly property int settingsToggleHandleSize: scaled(20)
    readonly property int settingsSliderTrackWidth: scaled(140)
    readonly property int settingsSliderTrackHeight: scaled(6)
    readonly property int settingsSliderHandleSize: scaled(16)
    readonly property int settingsColorPreviewSize: scaled(30)
    readonly property int settingsColorPreviewRadius: scaled(9)
    readonly property int settingsColorPreviewInset: scaled(10)

    // The defaults for the settingspanel
    readonly property var settingDefaults: ({
        hoverEnabled: false,
        lockScreenMpris: true,
        enableLyrics: true,
        mediaShowTime: false,
        wallpaperPreviewEnabled: true,
        wallpaperAutoShuffleEnabled: false,
        wallpaperAutoShuffleInterval: 10 * 60,
        lockOnStart: true,
        idleLockTime: 300,
        idleSleepTime: 900,
        updateTreshold: 125,
        updateNotifStart: 300000,
        updateNotifRunning: 900000,
        notifTimer: 3000,
        hoverTimer: 50,
        workspaceCount: 5,
        pomodoroTime: 25 * 60,
        breakTime: 5 * 60,
        idleMonitor: false,
        disablePopups: false,
        activateLinux: false,
        uiColorSource: "background",
        textColorSource: "foreground",
        iconColorSource: "color13",
        borderColorSource: "color12",
        buttonColorSource: "color9",
        lockscreenColorSource: "color11",
        backgroundColorUISource: "color8",
        shadowColorValue: "#000000",
        activePasswordPreset: "oneZero",
        customPresetName: "",
        customPasswordPreset: "",
        customPasswordPresets: "[]",
        preferredMonitorIndex: preferredMonitorIndex,
        lockScreenClockSec: true,
        lockscreenDate: true,
        notchClockSec: true,
        compactVisualizerSize: 5,
        enableVisualizer: true,
        enableMusicIcon: true,
        screenTimeEnabled: true,
        screenTimeBarIndicator: true,
        screenTimeNotifyOnLimit: true,
        screenTimeDailyLimit: 0,
        screenTimeAppLimitsJson: "{}",
        screenTimeExcludedAppsJson: "[]",
    })

    property bool hoverEnabled: settingDefaults.hoverEnabled
    property bool clickEnabled: !hoverEnabled
    property bool lockScreenMpris: settingDefaults.lockScreenMpris
    property bool enableLyrics: settingDefaults.enableLyrics
    property bool mediaShowTime: settingDefaults.mediaShowTime
    property bool wallpaperPreviewEnabled: settingDefaults.wallpaperPreviewEnabled
    property bool wallpaperAutoShuffleEnabled: settingDefaults.wallpaperAutoShuffleEnabled
    property int wallpaperAutoShuffleInterval: settingDefaults.wallpaperAutoShuffleInterval
    property bool lockOnStart: settingDefaults.lockOnStart
    property bool lockScreenClockSec: settingDefaults.lockScreenClockSec
    property bool lockscreenDate: settingDefaults.lockscreenDate
    property bool notchClockSec: settingDefaults.notchClockSec
    property bool enableVisualizer: settingDefaults.enableVisualizer
    property bool enableMusicIcon: settingDefaults.enableMusicIcon
    property bool screenTimeEnabled: settingDefaults.screenTimeEnabled
    property bool screenTimeBarIndicator: settingDefaults.screenTimeBarIndicator
    property bool screenTimeNotifyOnLimit: settingDefaults.screenTimeNotifyOnLimit
    property int screenTimeDailyLimit: settingDefaults.screenTimeDailyLimit
    property string screenTimeAppLimitsJson: settingDefaults.screenTimeAppLimitsJson
    property string screenTimeExcludedAppsJson: settingDefaults.screenTimeExcludedAppsJson

    property int idleLockTime: settingDefaults.idleLockTime
    property int idleSleepTime: settingDefaults.idleSleepTime
    property int updateTreshold: settingDefaults.updateTreshold
    property int updateNotifStart: settingDefaults.updateNotifStart
    property int updateNotifRunning: settingDefaults.updateNotifRunning
    property int notifTimer: settingDefaults.notifTimer
    property int hoverTimer: settingDefaults.hoverTimer
    property int workspaceCount: settingDefaults.workspaceCount
    property int preferredMonitorIndex: settingDefaults.preferredMonitorIndex
    property int compactVisualizerSize: settingDefaults.compactVisualizerSize

    property var monitorOptions: {
        let options = [];
        for (let i = 0; i < Quickshell.screens.length; i++) {
            let s = Quickshell.screens[i];
            let displayName = s.name ? s.name : ("Display " + (i + 1));
            options.push({ value: i.toString(), label: displayName });
        }
        return options;
    }

    // Colors
    readonly property var colorSources: [
        { value: "background", label: "Background" },
        { value: "foreground", label: "Foreground" },
        { value: "cursor", label: "Cursor" },
        { value: "color0", label: "Color 0" }, { value: "color1", label: "Color 1" },
        { value: "color2", label: "Color 2" }, { value: "color3", label: "Color 3" },
        { value: "color4", label: "Color 4" }, { value: "color5", label: "Color 5" },
        { value: "color6", label: "Color 6" }, { value: "color7", label: "Color 7" },
        { value: "color8", label: "Color 8" }, { value: "color9", label: "Color 9" },
        { value: "color10", label: "Color 10" }, { value: "color11", label: "Color 11" },
        { value: "color12", label: "Color 12" }, { value: "color13", label: "Color 13" },
        { value: "color14", label: "Color 14" }, { value: "color15", label: "Color 15" }
    ]

    function colorFromSource(source) {
        const color = Colors[source]
        return color === undefined ? Colors.background : color
    }

    property string uiColorSource: settingDefaults.uiColorSource
    property string textColorSource: settingDefaults.textColorSource
    property string iconColorSource: settingDefaults.iconColorSource
    property string borderColorSource: settingDefaults.borderColorSource
    property string buttonColorSource: settingDefaults.buttonColorSource
    property string lockscreenColorSource: settingDefaults.lockscreenColorSource
    property string backgroundColorUISource: settingDefaults.backgroundColorUISource
    property string shadowColorValue: settingDefaults.shadowColorValue

    readonly property color uiColor: colorFromSource(uiColorSource)
    readonly property color textColor: colorFromSource(textColorSource)
    readonly property color iconColor: colorFromSource(iconColorSource)
    readonly property color borderColor: colorFromSource(borderColorSource)
    readonly property color buttonColor: colorFromSource(buttonColorSource)
    readonly property color lockscreenColor: colorFromSource(lockscreenColorSource)
    readonly property color backgroundColorUI: colorFromSource(backgroundColorUISource)
    readonly property color shadowColor: shadowColorValue

    // Password presets
    readonly property var oneZero: ["1", "0"]
    readonly property var fullRandom: ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "q", "r", "s", "t", "u", "v", "w", "x", "y", "z", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
    readonly property var blocks: ["■", "◼", "◾", "▪", "⬝", "▢", "▅", "█", "▮", "▯"]
    readonly property var mineCraft: ["ᔑ", "ʖ", "ᓵ", "↸", "ᒷ", "⎓", "⊣", "⍑", "╎", "⋮", "ꖌ", "ꖎ", "ᒲ", "リ", "𝙹", "!¡", "ᑑ", "∷", "ᓭ", "ℸ ̣", "⚍", "⍊", "∴", "̇/", "||", "⨅"]
    readonly property var matrix: ["ﾊ", "ﾐ", "ﾋ", "ｰ", "ｳ", "ｼ", "ﾅ", "ﾓ", "ﾆ", "ｻ"]
    readonly property var standard: [""]
    property string activePasswordPreset: settingDefaults.activePasswordPreset
    property string customPresetName: settingDefaults.customPresetName
    property string customPasswordPreset: settingDefaults.customPasswordPreset
    property string customPasswordPresets: settingDefaults.customPasswordPresets

    function savedCustomPasswordPresets() {
        try {
            const presets = JSON.parse(customPasswordPresets)
            return Array.isArray(presets) ? presets.filter(preset =>
                preset && typeof preset.name === "string" && typeof preset.glyphs === "string") : []
        } catch (error) {
            return []
        }
    }

    readonly property var passwordPresetOptions: {
        const options = [
            { value: "standard", label: "Standard" },
            { value: "oneZero", label: "One / Zero" },
            { value: "fullRandom", label: "Full random" },
            { value: "blocks", label: "Blocks" },
            { value: "mineCraft", label: "Minecraft" },
            { value: "matrix", label: "Matrix" }
        ]
        savedCustomPasswordPresets().forEach(preset => {
            options.push({ value: "custom:" + preset.name, label: "Custom · " + preset.name })
        })
        return options
    }

    function customPresetGlyphs(presetId) {
        if (presetId === "custom")
            return customPasswordPreset
        if (typeof presetId !== "string" || !presetId.startsWith("custom:"))
            return ""
        const name = presetId.slice("custom:".length)
        const preset = savedCustomPasswordPresets().find(candidate => candidate.name === name)
        return preset ? preset.glyphs : ""
    }

    function saveCustomPasswordPreset() {
        const name = customPresetName.trim()
        const glyphs = customPasswordPreset
        if (name.length === 0 || glyphs.length === 0)
            return false

        const presets = savedCustomPasswordPresets()
        const index = presets.findIndex(preset => preset.name === name)
        const entry = { name: name, glyphs: glyphs }
        if (index === -1)
            presets.push(entry)
        else
            presets[index] = entry

        customPasswordPresets = JSON.stringify(presets)
        activePasswordPreset = "custom:" + name
        return true
    }

    function removeActiveCustomPasswordPreset() {
        if (!activePasswordPreset.startsWith("custom:"))
            return false

        const name = activePasswordPreset.slice("custom:".length)
        customPasswordPresets = JSON.stringify(savedCustomPasswordPresets().filter(preset => preset.name !== name))
        activePasswordPreset = settingDefaults.activePasswordPreset
        return true
    }

    function clearCustomPresetDraft() {
        customPresetName = ""
        customPasswordPreset = ""
    }

    function selectPasswordPreset(presetId) {
        activePasswordPreset = presetId
        if (typeof presetId !== "string" || !presetId.startsWith("custom:"))
            return

        const name = presetId.slice("custom:".length)
        const preset = savedCustomPasswordPresets().find(candidate => candidate.name === name)
        if (preset) {
            customPresetName = preset.name
            customPasswordPreset = preset.glyphs
        }
    }

    // ---- Hyprland variables.lua integration ----
    // Metadata for the variables in ~/.config/hypr/config/variables.lua.
    // The file is the source of truth: it is loaded on startup and every
    // edit is written back immediately. Only variables present in the file
    // show up as settings rows (hyprlandActiveVars), so adding or removing
    // a variable in the file never requires syncing this list — stale
    // metadata is simply unused. Defaults power the reset buttons.
    readonly property var hyprlandModOptions: [
        { value: "SUPER", label: "Super" },
        { value: "ALT", label: "Alt" },
        { value: "CTRL", label: "Ctrl" },
        { value: "SHIFT", label: "Shift" }
    ]
    readonly property var hyprlandLayoutOptions: [
        { value: "dwindle", label: "Dwindle" },
        { value: "master", label: "Master" },
        { value: "scrolling", label: "Scrolling" }
    ]

    readonly property var hyprlandDefaults: ({
        hyprMainMod: "SUPER",
        hyprSecondMod: "ALT",
        hyprTerminal: "ghostty",
        hyprFileManager: "dolphin",
        hyprBrowser: "zen-browser",
        hyprVolumeBrightness: 'os.getenv("HOME") .. "/.config/scripts/media/volume-brightness.sh"',
        hyprConfigDir: 'os.getenv("HOME") .. "/.config/hypr"',
        hyprScriptsDir: 'os.getenv("HOME") .. "/.config/scripts"',
        hyprWallpaperDir: 'os.getenv("HOME") .. "/Pictures/wallpapers"',
        hyprScreenshotDir: 'os.getenv("HOME") .. "/Pictures/Screenshots"',
        hyprCursorTheme: "Vimix",
        hyprCursorSize: "32",
        hyprFontFamily: "Noto-Sans",
        hyprFontMono: "Noto Sans Mono",
        hyprGapsIn: 5,
        hyprGapsOut: 15,
        hyprBorderSize: 2,
        hyprRounding: 16,
        hyprMasterRatio: 0.6,
        hyprScrollingRatio: 0.5,
        hyprActiveLayout: "scrolling",
        hyprAnimSpeed: 3,
        hyprAnimSpeedFast: 2,
        hyprAnimSpeedSlow: 5,
        hyprOpacityActive: 0.8,
        hyprOpacityInactive: 0.8,
        hyprOpacityFloat: 0.9,
        hyprOpacitySpecial: 0.6,
        hyprOpacityFull: 1,
    })

    readonly property var hyprlandVars: ([
        { key: "hyprMainMod", file: "mainMod", kind: "string", label: "Main modifier", description: "Primary Hyprland modifier key.", type: "choice", options: hyprlandModOptions },
        { key: "hyprSecondMod", file: "secondMod", kind: "string", label: "Secondary modifier", description: "Secondary Hyprland modifier key.", type: "choice", options: hyprlandModOptions },
        { key: "hyprTerminal", file: "terminal", kind: "string", label: "Terminal", description: "Default terminal application.", type: "input" },
        { key: "hyprFileManager", file: "fileManager", kind: "string", label: "File manager", description: "Default file manager.", type: "input" },
        { key: "hyprBrowser", file: "browser", kind: "string", label: "Browser", description: "Default browser.", type: "input" },
        { key: "hyprVolumeBrightness", file: "volumeBrightness", kind: "raw", label: "Volume/brightness script", description: "Lua expression for the media helper script path.", type: "input" },
        { key: "hyprConfigDir", file: "configDir", kind: "raw", label: "Hyprland config directory", description: "Lua expression for the config directory.", type: "input" },
        { key: "hyprScriptsDir", file: "scriptsDir", kind: "raw", label: "Scripts directory", description: "Lua expression for the scripts directory.", type: "input" },
        { key: "hyprWallpaperDir", file: "wallpaperDir", kind: "raw", label: "Wallpapers directory", description: "Lua expression for the wallpaper directory.", type: "input" },
        { key: "hyprScreenshotDir", file: "screenshotDir", kind: "raw", label: "Screenshots directory", description: "Lua expression for the screenshots directory.", type: "input" },
        { key: "hyprCursorTheme", file: "cursorTheme", kind: "string", label: "Cursor theme", description: "Hyprland cursor theme.", type: "input" },
        { key: "hyprCursorSize", file: "cursorSize", kind: "string", label: "Cursor size", description: "Cursor size, stored as a quoted value.", type: "input" },
        { key: "hyprFontFamily", file: "fontFamily", kind: "string", label: "Font family", description: "Application font, matches the quickshell font.", type: "input" },
        { key: "hyprFontMono", file: "fontMono", kind: "string", label: "Monospace font", description: "Monospace font, matches the quickshell monospace font.", type: "input" },
        { key: "hyprGapsIn", file: "gapsIn", kind: "number", label: "Inner gaps", description: "Gaps between tiled windows.", type: "slider", min: 0, max: 50 },
        { key: "hyprGapsOut", file: "gapsOut", kind: "number", label: "Outer gaps", description: "Gaps between windows and monitor edges.", type: "slider", min: 0, max: 100 },
        { key: "hyprBorderSize", file: "borderSize", kind: "number", label: "Border size", description: "Window border thickness.", type: "slider", min: 0, max: 10 },
        { key: "hyprRounding", file: "rounding", kind: "number", label: "Rounding", description: "Window corner rounding.", type: "slider", min: 0, max: 50 },
        { key: "hyprMasterRatio", file: "masterRatio", kind: "number", label: "Master ratio", description: "Master stack split ratio, e.g. 0.6.", type: "input" },
        { key: "hyprScrollingRatio", file: "scrollingRatio", kind: "number", label: "Scrolling ratio", description: "Scrolling layout split ratio, e.g. 0.5.", type: "input" },
        { key: "hyprActiveLayout", file: "activeLayout", kind: "string", label: "Active layout", description: "Default window layout.", type: "choice", options: hyprlandLayoutOptions },
        { key: "hyprAnimSpeed", file: "animSpeed", kind: "number", label: "Animation speed", description: "General animation speed multiplier.", type: "slider", min: 1, max: 10 },
        { key: "hyprAnimSpeedFast", file: "animSpeedFast", kind: "number", label: "Fast animation speed", description: "Fast animation speed multiplier.", type: "slider", min: 1, max: 10 },
        { key: "hyprAnimSpeedSlow", file: "animSpeedSlow", kind: "number", label: "Slow animation speed", description: "Slow animation speed multiplier.", type: "slider", min: 1, max: 10 },
        { key: "hyprOpacityActive", file: "opacityActive", kind: "number", label: "Active opacity", description: "Opacity of focused windows.", type: "slider", min: 0, max: 100, factor: 0.01, suffix: "%" },
        { key: "hyprOpacityInactive", file: "opacityInactive", kind: "number", label: "Inactive opacity", description: "Opacity of unfocused windows.", type: "slider", min: 0, max: 100, factor: 0.01, suffix: "%" },
        { key: "hyprOpacityFloat", file: "opacityFloat", kind: "number", label: "Floating opacity", description: "Opacity of floating windows.", type: "slider", min: 0, max: 100, factor: 0.01, suffix: "%" },
        { key: "hyprOpacitySpecial", file: "opacitySpecial", kind: "number", label: "Special workspace opacity", description: "Opacity of the special workspace.", type: "slider", min: 0, max: 100, factor: 0.01, suffix: "%" },
        { key: "hyprOpacityFull", file: "opacityFull", kind: "number", label: "Full opacity", description: "Full opacity window value.", type: "slider", min: 0, max: 100, factor: 0.01, suffix: "%" },
    ])

    property string hyprMainMod: hyprlandDefaults.hyprMainMod
    property string hyprSecondMod: hyprlandDefaults.hyprSecondMod
    property string hyprTerminal: hyprlandDefaults.hyprTerminal
    property string hyprFileManager: hyprlandDefaults.hyprFileManager
    property string hyprBrowser: hyprlandDefaults.hyprBrowser
    property string hyprVolumeBrightness: hyprlandDefaults.hyprVolumeBrightness
    property string hyprConfigDir: hyprlandDefaults.hyprConfigDir
    property string hyprScriptsDir: hyprlandDefaults.hyprScriptsDir
    property string hyprWallpaperDir: hyprlandDefaults.hyprWallpaperDir
    property string hyprScreenshotDir: hyprlandDefaults.hyprScreenshotDir
    property string hyprCursorTheme: hyprlandDefaults.hyprCursorTheme
    property string hyprCursorSize: hyprlandDefaults.hyprCursorSize
    property string hyprFontFamily: hyprlandDefaults.hyprFontFamily
    property string hyprFontMono: hyprlandDefaults.hyprFontMono
    property int hyprGapsIn: hyprlandDefaults.hyprGapsIn
    property int hyprGapsOut: hyprlandDefaults.hyprGapsOut
    property int hyprBorderSize: hyprlandDefaults.hyprBorderSize
    property int hyprRounding: hyprlandDefaults.hyprRounding
    property real hyprMasterRatio: hyprlandDefaults.hyprMasterRatio
    property real hyprScrollingRatio: hyprlandDefaults.hyprScrollingRatio
    property string hyprActiveLayout: hyprlandDefaults.hyprActiveLayout
    property int hyprAnimSpeed: hyprlandDefaults.hyprAnimSpeed
    property int hyprAnimSpeedFast: hyprlandDefaults.hyprAnimSpeedFast
    property int hyprAnimSpeedSlow: hyprlandDefaults.hyprAnimSpeedSlow
    property real hyprOpacityActive: hyprlandDefaults.hyprOpacityActive
    property real hyprOpacityInactive: hyprlandDefaults.hyprOpacityInactive
    property real hyprOpacityFloat: hyprlandDefaults.hyprOpacityFloat
    property real hyprOpacitySpecial: hyprlandDefaults.hyprOpacitySpecial
    property real hyprOpacityFull: hyprlandDefaults.hyprOpacityFull

    property string hyprlandFilePath: "$HOME/.config/hypr/config/variables.lua"
    property var hyprlandLines: []
    property var hyprlandEntries: []
    property var hyprlandActiveVars: []
    property var hyprlandPending: null
    property bool hyprlandLoaded: false

    function hyprlandMetaByFile(fileKey) {
        for (let i = 0; i < hyprlandVars.length; i++)
            if (hyprlandVars[i].file === fileKey)
                return hyprlandVars[i]
        return null
    }

    function hyprlandMetaByKey(key) {
        for (let i = 0; i < hyprlandVars.length; i++)
            if (hyprlandVars[i].key === key)
                return hyprlandVars[i]
        return null
    }

    function hyprlandEscape(str) {
        return str.replace(/\\/g, "\\\\").replace(/"/g, '\\"')
    }

    function hyprlandUtf8Bytes(str) {
        const bytes = []
        for (let i = 0; i < str.length; i++) {
            let code = str.charCodeAt(i)
            if (code < 0x80) {
                bytes.push(code)
            } else if (code < 0x800) {
                bytes.push(0xC0 | (code >> 6), 0x80 | (code & 0x3F))
            } else if (code >= 0xD800 && code <= 0xDBFF && i + 1 < str.length) {
                const next = str.charCodeAt(++i)
                code = 0x10000 + ((code & 0x3FF) << 10) + (next & 0x3FF)
                bytes.push(0xF0 | (code >> 18), 0x80 | ((code >> 12) & 0x3F),
                           0x80 | ((code >> 6) & 0x3F), 0x80 | (code & 0x3F))
            } else {
                bytes.push(0xE0 | (code >> 12), 0x80 | ((code >> 6) & 0x3F), 0x80 | (code & 0x3F))
            }
        }
        return bytes
    }

    function hyprlandBase64(str) {
        const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        const bytes = hyprlandUtf8Bytes(str)
        let output = ""
        for (let i = 0; i < bytes.length; i += 3) {
            const b0 = bytes[i]
            const has1 = i + 1 < bytes.length
            const has2 = i + 2 < bytes.length
            const b1 = has1 ? bytes[i + 1] : 0
            const b2 = has2 ? bytes[i + 2] : 0
            output += chars[b0 >> 2]
            output += chars[((b0 & 3) << 4) | (b1 >> 4)]
            output += has1 ? chars[((b1 & 15) << 2) | (b2 >> 6)] : "="
            output += has2 ? chars[b2 & 63] : "="
        }
        return output
    }

    function hyprlandParse(content) {
        if (content.trim() === "") {
            hyprlandTemplate()
            return
        }
        const lines = content.split("\n")
        const parsed = []
        for (let i = 0; i < lines.length; i++) {
            const match = lines[i].match(/^(\s*)([A-Za-z_]\w*)(\s*=\s*)([\s\S]*)$/)
            if (!match)
                continue
            const meta = hyprlandMetaByFile(match[2])
            if (meta === null)
                continue
            const rest = match[4]
            let inString = false
            let commentIndex = -1
            for (let j = 0; j < rest.length; j++) {
                const ch = rest[j]
                if (ch === '"')
                    inString = !inString
                else if (!inString && ch === "-" && rest[j + 1] === "-") {
                    commentIndex = j
                    break
                }
            }
            let valuePart = rest
            let suffix = ""
            if (commentIndex >= 0) {
                valuePart = rest.substring(0, commentIndex)
                suffix = rest.substring(commentIndex)
            }
            const trailingWs = valuePart.match(/\s*$/)[0]
            if (trailingWs.length > 0) {
                valuePart = valuePart.substring(0, valuePart.length - trailingWs.length)
                suffix = trailingWs + suffix
            }
            let display = valuePart
            if (meta.kind === "string" && valuePart.length >= 2
                    && valuePart.startsWith('"') && valuePart.endsWith('"'))
                display = valuePart.substring(1, valuePart.length - 1)
                    .replace(/\\"/g, '"').replace(/\\\\/g, "\\")
            parsed.push({
                meta: meta,
                lineIndex: i,
                prefix: match[1] + match[2] + match[3],
                suffix: suffix,
                loaded: display
            })
        }
        hyprlandLines = lines
        hyprlandEntries = parsed
        const activeFiles = {}
        for (let i = 0; i < parsed.length; i++)
            activeFiles[parsed[i].meta.file] = true
        const active = []
        for (let i = 0; i < hyprlandVars.length; i++)
            if (activeFiles[hyprlandVars[i].file] === true)
                active.push(hyprlandVars[i])
        hyprlandActiveVars = active
        for (let i = 0; i < parsed.length; i++) {
            const entry = parsed[i]
            if (entry.meta.kind === "number") {
                const num = parseFloat(entry.loaded)
                if (isFinite(num))
                    root[entry.meta.key] = num
            } else {
                root[entry.meta.key] = entry.loaded
            }
        }
        hyprlandLoaded = true
    }

    function hyprlandDefaultDisplay(meta) {
        return String(hyprlandDefaults[meta.key])
    }

    function hyprlandTemplate() {
        const lines = []
        const parsed = []
        for (let i = 0; i < hyprlandVars.length; i++) {
            const meta = hyprlandVars[i]
            const display = hyprlandDefaultDisplay(meta)
            const rendered = meta.kind === "string" ? '"' + hyprlandEscape(display) + '"' : display
            lines.push(meta.file + " = " + rendered)
            parsed.push({
                meta: meta,
                lineIndex: lines.length - 1,
                prefix: meta.file + " = ",
                suffix: "",
                loaded: display
            })
        }
        hyprlandLines = lines
        hyprlandEntries = parsed
        hyprlandActiveVars = hyprlandVars.slice()
        hyprlandLoaded = true
    }

    function hyprlandCurrentDisplay(meta) {
        const value = root[meta.key]
        if (meta.kind === "number")
            return String(Math.round(Number(value) * 1000000) / 1000000)
        return String(value)
    }

    function hyprlandBuildLines() {
        const newLines = hyprlandLines.slice()
        for (let i = 0; i < hyprlandEntries.length; i++) {
            const entry = hyprlandEntries[i]
            const current = hyprlandCurrentDisplay(entry.meta)
            const unchanged = entry.meta.kind === "number"
                ? Number(current) === Number(entry.loaded)
                : current === entry.loaded
            if (unchanged)
                continue
            const rendered = entry.meta.kind === "string"
                ? '"' + hyprlandEscape(current) + '"' : current
            newLines[entry.lineIndex] = entry.prefix + rendered + entry.suffix
        }
        return newLines
    }

    function hyprlandMarkSaved() {
        if (hyprlandPending === null)
            return
        hyprlandLines = hyprlandPending.lines
        for (let i = 0; i < hyprlandEntries.length; i++) {
            const entry = hyprlandEntries[i]
            const display = hyprlandPending.displays[entry.meta.key]
            if (display !== undefined)
                entry.loaded = display
        }
        hyprlandPending = null
    }

    function hyprlandWrite() {
        if (!hyprlandLoaded)
            return
        const newLines = hyprlandBuildLines()
        const displays = {}
        for (let i = 0; i < hyprlandEntries.length; i++) {
            const entry = hyprlandEntries[i]
            displays[entry.meta.key] = hyprlandCurrentDisplay(entry.meta)
        }
        hyprlandPending = { lines: newLines, displays: displays }
        hyprlandWriteProcess.command = [
            "bash", "-c",
            "printf '%s' " + hyprlandBase64(newLines.join("\n"))
                + " | base64 -d > " + hyprlandFilePath + " && printf 'OK' || printf 'FAIL'"
        ]
        hyprlandWriteProcess.running = false
        hyprlandWriteProcess.running = true
    }

    function queueHyprlandWrite() {
        if (hyprlandLoaded)
            hyprlandWriteTimer.restart()
    }

    function noteSettingChanged(key) {
        if (hyprlandMetaByKey(key) !== null)
            queueHyprlandWrite()
    }

    property Timer hyprlandWriteTimer: Timer {
        interval: 400
        repeat: false
        onTriggered: root.hyprlandWrite()
    }

    property Process hyprlandReadProcess: Process {
        command: ["bash", "-c", "cat " + root.hyprlandFilePath]
        stdout: StdioCollector {
            onStreamFinished: root.hyprlandParse(this.text)
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim() !== "")
                    root.hyprlandTemplate()
            }
        }
    }

    property Process hyprlandWriteProcess: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text.trim() === "OK")
                    root.hyprlandMarkSaved()
            }
        }
    }

    Component.onCompleted: {
        hyprlandReadProcess.running = true
        if (activePasswordPreset === "custom" && customPasswordPreset.length > 0) {
            customPresetName = "Imported custom"
            saveCustomPasswordPreset()
        } else if (activePasswordPreset === "custom") {
            activePasswordPreset = settingDefaults.activePasswordPreset
        }
        if (profilePicture === "" && legacyProfilePictureSettings.savedPfp !== "")
            profilePicture = legacyProfilePictureSettings.savedPfp.toString()
        clearCustomPresetDraft()
    }

    // Central Shell & Overlay State
    property bool settingsOpen: false
    property var settingsCategories: []
    property int requestedSettingsCategory: 0
    property string highlightedSettingKey: ""
    property var currentSettingsCategory: ({
        name: "Shell",
        icon: "",
        subtitle: "Interaction & layout"
    })

    function openSettings(openLauncher) {
        if (lockScreen)
            return;

        const shouldOpenLauncher = (openLauncher === undefined) ? true : openLauncher;

        controlCenter = false;
        wallpaperPicker = false;
        wallpaperPreview = false;
        powerMenu = false;
        toolBar = false;
        notifWidget = false;
        expandedState = false;
        volumeOSD = false;
        brightnessOSD = false;
        osdPreExpanded = false;
        workspacesHidden = true;
        systemHidden = true;
        settingsOpen = true;

        if (shouldOpenLauncher) {
            launcherMode = "settings";
            launcherOpen = true;
        } else {
            launcherOpen = false;
            launcherMode = "apps";
        }
    }

    function openSettingsTo(categoryIndex, settingKey) {
        if (lockScreen)
            return;

        requestedSettingsCategory = Math.max(0, categoryIndex || 0);
        highlightedSettingKey = settingKey || "";

        if (!settingsOpen) {
            openSettings(false);
        }
    }

    function closeSettings() {
        if (settingsOpen) {
            highlightedSettingKey = "";
            settingsOpen = false;
            workspacesHidden = focusMode;
            systemHidden = focusMode;
            launcherOpen = false;
            launcherMode = "apps";
        }
    }

    function toggleSettings() {
        if (settingsOpen)
            closeSettings();
        else
            openSettings(true);
    }

    readonly property bool screenTimeOpen: launcherOpen && launcherMode === "screentime"

    function openScreenTime() {
        if (lockScreen)
            return;

        if (settingsOpen)
            closeSettings();
        controlCenter = false;
        wallpaperPicker = false;
        wallpaperPreview = false;
        powerMenu = false;
        toolBar = false;
        notifWidget = false;
        expandedState = false;
        volumeOSD = false;
        brightnessOSD = false;
        osdPreExpanded = false;
        launcherMode = "screentime";
        launcherOpen = true;
    }

    function closeScreenTime() {
        if (launcherOpen && launcherMode === "screentime")
            launcherOpen = false;
    }

    function toggleScreenTime() {
        if (screenTimeOpen)
            closeScreenTime();
        else
            openScreenTime();
    }

    property string currentProfile: "balanced"
    property bool expandedState: false
    property bool powerMenu: false
    property bool notifWidget: false
    property bool lockScreen: false
    property var currentNotif: null
    property int activeAnimationUI: animationTypeUI
    property int activeDurationUI: animationDurationUI
    property bool notchHidden: false
    property bool workspacesHidden: false
    property bool systemHidden: false
    property bool controlCenter: false
    property bool idleMonitor: settingDefaults.idleMonitor
    property bool disablePopups: settingDefaults.disablePopups
    property bool focusMode: false
    property bool focused: false 
    property int pomodoroTime: settingDefaults.pomodoroTime
    property int breakTime: settingDefaults.breakTime
    property bool pomodoroClock: false
    property int pomodoroTimeLeft: pomodoroTime
    property bool pomodoroIsRunning: false
    property bool pomodoroIsBreak: false
    property bool wallpaperPicker: launcherOpen && launcherMode === "wallpaper"
    property bool wallpaperPreview: false
    property string previewPath: ""
    property string profilePicture: ""
    property bool activateLinux: settingDefaults.activateLinux
    property bool volumeOSD: false
    property bool brightnessOSD: false
    property bool osdPreExpanded: false
    property bool toolBar: false
    property bool snippingMode: false
    property string captureAction: "screenshot"
    property bool isRecording: false
    property bool launcherOpen: false
    property string launcherMode: "apps"
    property string fontFamily: "Noto-Sans"

    // Media player selection: prefer whoever is actually playing, with Spotify
    // as the preferred default when nothing is playing.
    function pickActivePlayer(players) {
        if (!players || players.length === 0)
            return null

        let spotify = null
        for (let i = 0; i < players.length; i++) {
            const player = players[i]
            const identity = String(player.identity || "").toLowerCase()
            const desktopEntry = String(player.desktopEntry || "").toLowerCase()
            if (identity === "spotify" || desktopEntry === "spotify")
                spotify = player
        }

        if (spotify && spotify.isPlaying)
            return spotify

        for (let i = 0; i < players.length; i++)
            if (players[i].isPlaying)
                return players[i]

        return spotify || players[0]
    }

    onLauncherModeChanged: {
        if (settingsOpen && launcherMode !== "settings") {
            launcherMode = "settings";
        }
    }

    onLockScreenChanged: {
        if (lockScreen) {
            closeSettings();
            closeScreenTime();
        }
    }

    onWallpaperPickerChanged: {
        if (wallpaperPicker) {
            if (settingsOpen) closeSettings();
            closeScreenTime();
        }
    }

    onPowerMenuChanged: {
        if (powerMenu) {
            if (settingsOpen) closeSettings();
            closeScreenTime();
        }
    }

    onToolBarChanged: {
        if (toolBar) {
            if (settingsOpen) closeSettings();
            closeScreenTime();
        }
    }

    onNotifWidgetChanged: {
        if (notifWidget) {
            if (settingsOpen) closeSettings();
            closeScreenTime();
        }
    }

    onControlCenterChanged: {
        if (controlCenter) {
            if (settingsOpen) closeSettings();
            closeScreenTime();
        }
    }

    property Settings legacyProfilePictureSettings: Settings {
        property url savedPfp: ""
    }

    onPomodoroTimeChanged: {
        if (!pomodoroIsRunning && !pomodoroIsBreak)
            pomodoroTimeLeft = pomodoroTime
    }

    onBreakTimeChanged: {
        if (!pomodoroIsRunning && pomodoroIsBreak)
            pomodoroTimeLeft = breakTime
    }

    // Persistence
    property Settings settings: Settings {
        category: "QuickshellSettings"
        
        // State
        property alias idleMonitor: root.idleMonitor
        property alias disablePopups: root.disablePopups
        property alias activateLinux: root.activateLinux
        property alias currentProfile: root.currentProfile
        property alias profilePicture: root.profilePicture
        
        // Settings
        property alias hoverEnabled: root.hoverEnabled
        property alias lockScreenMpris: root.lockScreenMpris
        property alias enableLyrics: root.enableLyrics
        property alias mediaShowTime: root.mediaShowTime
        property alias wallpaperPreviewEnabled: root.wallpaperPreviewEnabled
        property alias wallpaperAutoShuffleEnabled: root.wallpaperAutoShuffleEnabled
        property alias wallpaperAutoShuffleInterval: root.wallpaperAutoShuffleInterval
        property alias lockOnStart: root.lockOnStart
        property alias preferredMonitorIndex: root.preferredMonitorIndex
        property alias lockScreenClockSec: root.lockScreenClockSec
        property alias lockscreenDate: root.lockscreenDate
        property alias notchClockSec: root.notchClockSec
        property alias enableVisualizer: root.enableVisualizer
        property alias enableMusicIcon: root.enableMusicIcon
        property alias screenTimeEnabled: root.screenTimeEnabled
        property alias screenTimeBarIndicator: root.screenTimeBarIndicator
        property alias screenTimeNotifyOnLimit: root.screenTimeNotifyOnLimit
        property alias screenTimeDailyLimit: root.screenTimeDailyLimit
        property alias screenTimeAppLimitsJson: root.screenTimeAppLimitsJson
        property alias screenTimeExcludedAppsJson: root.screenTimeExcludedAppsJson
        
        // Integers
        property alias idleLockTime: root.idleLockTime
        property alias idleSleepTime: root.idleSleepTime
        property alias workspaceCount: root.workspaceCount
        property alias hoverTimer: root.hoverTimer
        property alias notifTimer: root.notifTimer
        property alias updateTreshold: root.updateTreshold
        property alias updateNotifStart: root.updateNotifStart
        property alias updateNotifRunning: root.updateNotifRunning
        property alias pomodoroTime: root.pomodoroTime
        property alias breakTime: root.breakTime
        property alias compactVisualizerSize: root.compactVisualizerSize
        
        // Colour palette sources
        property alias uiColorSource: root.uiColorSource
        property alias textColorSource: root.textColorSource
        property alias iconColorSource: root.iconColorSource
        property alias borderColorSource: root.borderColorSource
        property alias buttonColorSource: root.buttonColorSource
        property alias lockscreenColorSource: root.lockscreenColorSource
        property alias backgroundColorUISource: root.backgroundColorUISource
        property alias shadowColorValue: root.shadowColorValue

        // Password settings
        property alias activePasswordPreset: root.activePasswordPreset
        property alias customPresetName: root.customPresetName
        property alias customPasswordPreset: root.customPasswordPreset
        property alias customPasswordPresets: root.customPasswordPresets
    }
}