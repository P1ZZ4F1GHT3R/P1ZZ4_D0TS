import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import Quickshell
import Quickshell.Io
import "../Common"
import "../"
import "Launcher"
import "Launcher/launcherLogic.js" as Logic

Rectangle {
    id: root

    Settings {
        id: appUsageSettings
        category: "Launcher"
        property string usageJson: "{}"
    }

    ListModel {
        id: resultsModel
        dynamicRoles: true
    }

    readonly property real itemHeight: Variables.fontSize * 2.5
    readonly property real gridItemSize: Variables.fontSize * 3
    readonly property real baseHeight: searchMode === "wallpaper"
        ? Variables.borderWidth * 4 + Variables.spacing * 2
        : Variables.launcherSearchHeight + Variables.borderWidth * 4 + Variables.spacing * 2
    readonly property bool isGridMode: searchMode === "emoji" || searchMode === "nerdfont"
    readonly property int gridColumns: Math.max(1, Math.floor((root.width - Variables.spacing * 2) / gridItemSize))
    readonly property real calculatedListHeight: isGridMode
        ? Math.ceil(resultsModel.count / gridColumns) * gridItemSize
        : resultsModel.count * itemHeight
    readonly property real maxListHeight: Variables.launcherExpandedHeight - baseHeight
    readonly property real clipboardPaneSize: maxListHeight + Variables.spacing
    readonly property bool searchFocused: searchInput.hasFocus

    function focusSearch() {
        searchInput.needsInitialFocus = true;
        searchInput.forceInputFocus();
    }

    Component.onCompleted: {
        if (!Variables.settingsOpen && Variables.launcherMode === "settings") {
            Variables.launcherMode = "apps";
        }
        root.searchMode = Variables.launcherMode;
    }

    readonly property real wallpaperExtraHeight: (searchMode === "wallpaper" && wallpaperLoader.item)
        ? wallpaperLoader.item.menuExtensionHeight
        : 0

    readonly property real screentimeWidth: (screentimeLoader.item ? screentimeLoader.item.desiredWidth : Variables.screenTimePopupWidth) + Variables.spacing * 2
    readonly property real screentimeHeight: (screentimeLoader.item ? screentimeLoader.item.desiredHeight : Variables.screenTimePopupHeight) + Variables.spacing + Variables.borderWidth * 4

    implicitWidth: Variables.launcherOpen ? (
        searchMode === "screentime" ? screentimeWidth :
        (Variables.wallpaperPicker || searchMode === "wallpaper")
        ? Variables.wallpaperPickerWidth
        : (searchMode === "clipboard" ? Variables.launcherWidth + Variables.clipboardExtraWidth : Variables.launcherWidth)
    ) : Variables.launcherWidth / 3
    implicitHeight: Variables.launcherOpen ? (
        searchMode === "screentime" ? screentimeHeight :
        searchMode === "wallpaper" ? baseHeight + Variables.wallpaperPickerHeight + wallpaperExtraHeight :
        searchMode === "clipboard" ? baseHeight + maxListHeight :
        (searchInput.text.trim().length > 0 || (searchMode !== "apps" && searchMode !== "settings")
            ? baseHeight + Math.min(calculatedListHeight, maxListHeight)
            : baseHeight)
    ) : 0

    color: Variables.uiColor
    topLeftRadius: Variables.radius
    topRightRadius: Variables.radius

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Variables.launcherOpen
                ? Variables.activeDurationUI * 0.8
                : Variables.activeDurationUI
            easing.type: Variables.activeAnimationUI
            easing.overshoot: Variables.launcherOpen ? 1.15 : 0.85
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Variables.launcherOpen
                ? Variables.activeDurationUI
                : Variables.activeDurationUI * 0.8
            easing.type: Variables.activeAnimationUI
            easing.overshoot: Variables.launcherOpen ? 1.15 : 0.85
        }
    }

    property var allEmojis: []
    property var allNerdIcons: []

    property string searchMode: Variables.launcherMode

    onSearchModeChanged: {
        if (Variables.settingsOpen && searchMode !== "settings") {
            Variables.launcherMode = "settings";
            searchMode = "settings";
            return;
        }

        if (searchMode === "wallpaper") {
            Variables.wallpaperPicker = true;
            if (wallpaperLoader.item) {
                wallpaperLoader.item.forceActiveFocus();
            }
        } else if (searchMode === "screentime") {
            Variables.wallpaperPicker = false;
            if (screentimeLoader.item) {
                screentimeLoader.item.forceActiveFocus();
            }
        } else {
            Variables.wallpaperPicker = false;
            if (Variables.launcherOpen) {
                focusSearch();
            }
            if (searchMode === "emoji") loadEmojis();
            if (searchMode === "nerdfont") loadNerdIcons();
            if (searchMode === "settings") {
                resultsModel.clear();
                if (searchInput.text.trim().length > 0) {
                    filterResults(searchInput.text);
                }
            }
        }
    }

    function loadEmojis() {
        if (allEmojis.length > 0) return;
        let xhrEmoji = new XMLHttpRequest();
        xhrEmoji.open("GET", "https://raw.githubusercontent.com/github/gemoji/master/db/emoji.json");
        xhrEmoji.onreadystatechange = function() {
            if (xhrEmoji.readyState === XMLHttpRequest.DONE && xhrEmoji.status === 200) {
                let data = JSON.parse(xhrEmoji.responseText);
                let emojis = [];
                for (let i = 0; i < data.length; i++) {
                    if (data[i].emoji) {
                        emojis.push({
                            char: data[i].emoji,
                            desc: data[i].description || "",
                            aliases: data[i].aliases ? data[i].aliases.join(" ") : ""
                        });
                    }
                }
                root.allEmojis = emojis;
                if (root.searchMode === "emoji") filterResults(searchInput.text);
            }
        }
        xhrEmoji.send();
    }

    function loadNerdIcons() {
        if (allNerdIcons.length > 0) return;
        let xhrNf = new XMLHttpRequest();
        xhrNf.open("GET", "https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/glyphnames.json");
        xhrNf.onreadystatechange = function() {
            if (xhrNf.readyState === XMLHttpRequest.DONE && xhrNf.status === 200) {
                let data = JSON.parse(xhrNf.responseText);
                let icons = [];
                for (let key in data) {
                    if (key === "METADATA") continue;
                    let item = data[key];
                    let glyphChar = item.char || (item.code ? String.fromCharCode(parseInt(item.code, 16)) : "");
                    if (glyphChar) {
                        icons.push({
                            char: glyphChar,
                            name: key.replace(/^nf-/, "").replace(/_/g, "-")
                        });
                    }
                }
                root.allNerdIcons = icons;
                if (root.searchMode === "nerdfont") filterResults(searchInput.text);
            }
        }
        xhrNf.send();
    }

    // Background providers

    ClipboardFetcher {
        id: clipboardFetcher
        onEntriesChanged: {
            if (root.searchMode === "clipboard") filterResults(searchInput.text);
        }
    }

    FileSearch {
        id: fileSearch
        onResultsReady: {
            resultsModel.clear();
            for (let i = 0; i < fileSearch.results.length; i++) {
                resultsModel.append({
                    displayTitle: fileSearch.results[i].split('/').pop(),
                    actionData: fileSearch.results[i],
                    extraData: "",
                    displayIcon: "text-x-generic",
                    displayGlyph: "",
                    displayBadge: "",
                    resultType: "file"
                });
            }
            resultsList.currentIndex = 0;
        }
    }

    Process { id: actionProcess }

    // Visuals

    ConcaveCorners {
        anchors.fill: parent
    }

    MouseArea {
        anchors.fill: parent
        enabled: Variables.launcherOpen && root.searchMode !== "wallpaper" && root.searchMode !== "screentime"
        onPressed: mouse => {
            root.focusSearch();
            mouse.accepted = false;
        }
    }

    Keys.onEscapePressed: (event) => {
        if (root.searchMode === "screentime") {
            Variables.launcherOpen = false;
            event.accepted = true;
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: Variables.spacing
        anchors.bottomMargin: Variables.borderWidth * 4
        clip: true

        ColumnLayout {
            anchors.fill: parent
            spacing: Variables.spacing
            opacity: Variables.launcherOpen ? 1.0 : 0.0

            Behavior on opacity {
                NumberAnimation {
                    duration: Variables.fadeAnimation
                    easing.type: Easing.OutCubic
                }
            }

            SearchBar {
                id: searchInput
                Layout.fillWidth: true
                visible: root.searchMode !== "wallpaper" && root.searchMode !== "screentime"
                Layout.preferredHeight: Variables.launcherSearchHeight
                Layout.alignment: Qt.AlignTop
                inputActive: root.searchMode !== "wallpaper" && root.searchMode !== "screentime"
                gridMode: root.isGridMode

                placeholderText: {
                    if (root.searchMode === "clipboard") return "Search clipboard...";
                    if (root.searchMode === "files") return "Search files...";
                    if (root.searchMode === "emoji") return "Search emojis...";
                    if (root.searchMode === "nerdfont") return "Search NerdFont icons...";
                    if (root.searchMode === "settings") return "Search settings...";
                    return "Search apps (type / for commands)...";
                }

                onTextEdited: (newText) => {
                    if (!Variables.settingsOpen && newText.startsWith("/") && root.searchMode !== "apps") {
                        Variables.launcherMode = "apps";
                    }
                    if (root.searchMode === "files") {
                        fileSearch.search(newText);
                    } else {
                        filterResults(newText);
                    }
                }

                onEscapePressed: {
                    if (Variables.settingsOpen) {
                        Variables.closeSettings();
                    } else {
                        Variables.launcherOpen = false;
                        Variables.wallpaperPicker = false;
                    }
                }

                onBackspaceEmptyPressed: {
                    if (root.searchMode !== "apps" && !Variables.settingsOpen) {
                        Variables.launcherMode = "apps";
                        filterResults("");
                    }
                }

                onLeftPressed: resultsGrid.moveCurrentIndexLeft()
                onRightPressed: resultsGrid.moveCurrentIndexRight()

                onDownPressed: {
                    if (root.isGridMode) resultsGrid.moveCurrentIndexDown();
                    else resultsList.incrementCurrentIndex();
                }

                onUpPressed: {
                    if (root.isGridMode) resultsGrid.moveCurrentIndexUp();
                    else resultsList.decrementCurrentIndex();
                }

                onReturnPressed: {
                    if (resultsModel.count > 0) {
                        let activeIdx = root.isGridMode ? resultsGrid.currentIndex : resultsList.currentIndex;
                        let item = resultsModel.get(activeIdx);
                        executeResult(item.resultType, item.actionData, item.extraData || "");
                    }
                }
            }

            ResultsList {
                id: resultsList
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.rightMargin: root.searchMode === "clipboard" ? root.clipboardPaneSize + Variables.spacing : 0
                visible: (searchInput.text.trim().length > 0 || (root.searchMode !== "apps" && root.searchMode !== "settings")) && !root.isGridMode && root.searchMode !== "wallpaper" && root.searchMode !== "screentime"
                model: resultsModel
                searchMode: root.searchMode
                itemHeight: root.itemHeight
                onResultActivated: (type, data, extra) => executeResult(type, data, extra)
            }

            ResultsGrid {
                id: resultsGrid
                Layout.preferredWidth: root.gridColumns * cellWidth
                Layout.alignment: Qt.AlignHCenter
                Layout.fillHeight: true
                cellWidth: root.gridItemSize
                cellHeight: root.gridItemSize
                visible: (searchInput.text.length > 0 || root.searchMode !== "apps") && root.isGridMode && root.searchMode !== "wallpaper"
                model: resultsModel
                onResultActivated: (type, data, extra) => executeResult(type, data, extra)
            }

            Loader {
                id: wallpaperLoader
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: Variables.wallpaperPickerHeight + root.wallpaperExtraHeight
                visible: root.searchMode === "wallpaper"
                active: true
                onLoaded: if (visible) item.forceActiveFocus()
                source: "WallpaperPicker.qml"
            }

            Loader {
                id: screentimeLoader
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: root.searchMode === "screentime"
                visible: active
                onLoaded: if (visible && item) item.forceActiveFocus()
                sourceComponent: ScreenTimeView {
                    embedded: true
                    focus: true
                }
            }
        }

        ClipboardDetail {
            id: clipboardDetail
            visible: root.searchMode === "clipboard"
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: Variables.launcherSearchHeight + Variables.spacing
            anchors.bottom: parent.bottom
            width: root.clipboardPaneSize
            model: resultsModel
            currentIndex: resultsList.currentIndex
            searchText: searchInput.text
        }
    }

    function filterResults(query) {
        if (root.searchMode === "files") return;

        resultsModel.clear()
        let lowerQuery = query.toLowerCase()
        let scoredItems = []

        if (root.searchMode === "apps") {
            if (query.length === 0) return;

            let calcVal = Logic.evaluateMath(query);
            if (calcVal !== null) {
                scoredItems.push({
                    title: "= " + calcVal,
                    data: String(calcVal),
                    extra: "",
                    icon: "accessories-calculator",
                    glyph: "",
                    badge: "",
                    type: "calc",
                    score: 9999
                });
            }

            if (query.startsWith("/")) {
                scoredItems = scoredItems.concat(Logic.slashCommandItems(lowerQuery.substring(1)));
            } else {
                let allApps = [...DesktopEntries.applications.values];
                let usageCache = {};
                try { usageCache = JSON.parse(appUsageSettings.usageJson || "{}"); } catch (e) {}
                scoredItems = scoredItems.concat(Logic.appItems(allApps, lowerQuery, usageCache));
            }
        } else if (root.searchMode === "settings") {
            if (query.trim().length === 0) return;
            scoredItems = Logic.collectMatchingSettings(Variables.settingsCategories || [], lowerQuery.trim(), false);
        } else if (root.searchMode === "clipboard") {
            scoredItems = Logic.clipboardItems(clipboardFetcher.entries, query, lowerQuery);
        } else if (root.searchMode === "emoji") {
            scoredItems = Logic.emojiItems(root.allEmojis, query, lowerQuery);
        } else if (root.searchMode === "nerdfont") {
            scoredItems = Logic.nerdIconItems(root.allNerdIcons, query, lowerQuery);
        }

        if (query.length > 0) {
            scoredItems.sort((a, b) => b.score - a.score);
        }

        let max = Math.min(scoredItems.length, root.isGridMode ? 999 : 20);
        for (let i = 0; i < max; i++) {
            resultsModel.append({
                displayTitle: scoredItems[i].title,
                actionData: scoredItems[i].data,
                extraData: scoredItems[i].extra,
                displayIcon: scoredItems[i].icon || "",
                displayGlyph: scoredItems[i].glyph || "",
                displayBadge: scoredItems[i].badge || "",
                resultType: scoredItems[i].type
            });
        }
        resultsList.currentIndex = 0;
        resultsGrid.currentIndex = 0;
    }

    function executeResult(type, data, extra) {
        if (type === "mode") {
            if (Variables.settingsOpen) return;
            if (data === "screentime") {
                searchInput.text = "";
                resultsModel.clear();
                Variables.openScreenTime();
                return;
            }
            Variables.launcherMode = data;
            searchInput.text = "";
            resultsModel.clear();
            if (data === "clipboard") clipboardFetcher.refresh();
            if (data === "emoji") loadEmojis();
            if (data === "nerdfont") loadNerdIcons();
            if (data === "emoji" || data === "nerdfont") filterResults("");
            if (data === "wallpaper") {
                Variables.wallpaperPicker = true;
                Variables.wallpaperPreview = true;
            }
            return;
        } else if (type === "setting") {
            const catIdx = parseInt(data) || 0;
            Variables.launcherOpen = false;
            Variables.wallpaperPicker = false;
            Variables.openSettingsTo(catIdx, extra || "");
            return;
        } else if (type === "app") {
            let usageCache = {};
            try { usageCache = JSON.parse(appUsageSettings.usageJson || "{}"); } catch (e) {}
            usageCache[extra] = (usageCache[extra] || 0) + 1;
            appUsageSettings.usageJson = JSON.stringify(usageCache);

            appUsageSettings.sync();

            let entry = DesktopEntries.byId(extra);
            if (entry) {
                entry.execute();
            }

            Variables.launcherOpen = false;
            Variables.wallpaperPicker = false;
            return;
        } else if (type === "clipboard") {
            let safeData = "'" + data.replace(/'/g, "'\\''") + "'";
            if (extra && extra.length > 0) {
                actionProcess.command = ["/bin/bash", "-c", "printf \"%s\\n\" " + safeData + " | cliphist decode | wl-copy -t image/" + extra];
            } else {
                actionProcess.command = ["/bin/bash", "-c", "printf \"%s\\n\" " + safeData + " | cliphist decode | wl-copy"];
            }
        } else if (type === "file") {
            let safePath = "'" + data.replace(/'/g, "'\\''") + "'";
            actionProcess.command = ["/bin/bash", "-c", "xdg-open " + safePath + " &"];
        } else if (type === "emoji" || type === "nerdfont" || type === "calc") {
            actionProcess.command = ["/bin/bash", "-c", "printf \"%s\" '" + data + "' | wl-copy"];
        }

        actionProcess.running = true;
        Variables.launcherOpen = false;
        Variables.wallpaperPicker = false;
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() {
            if (Variables.launcherOpen && root.searchMode === "apps" && searchInput.text.trim().length > 0) {
                root.filterResults(searchInput.text);
            }
        }
    }

    Connections {
        target: Variables
        function onLauncherModeChanged() {
            if (Variables.settingsOpen && Variables.launcherMode !== "settings") {
                Variables.launcherMode = "settings";
                return;
            }
            if (root.searchMode !== Variables.launcherMode)
                root.searchMode = Variables.launcherMode;

            if (Variables.launcherOpen && Variables.launcherMode === "clipboard") {
                searchInput.text = "";
                resultsModel.clear();
                clipboardFetcher.refresh();
            }
            if (Variables.launcherOpen && Variables.launcherMode === "emoji") {
                searchInput.text = "";
                resultsModel.clear();
                loadEmojis();
                filterResults("");
            }
        }

        function onLauncherOpenChanged() {
            if (Variables.launcherOpen) {
                if (Variables.settingsOpen) {
                    Variables.launcherMode = "settings";
                } else if (Variables.launcherMode === "settings") {
                    Variables.launcherMode = "apps";
                }
                root.searchMode = Variables.launcherMode;
                searchInput.needsInitialFocus = true;
                searchInput.text = "";
                resultsModel.clear();
                if (Variables.launcherMode === "clipboard") clipboardFetcher.refresh();
                if (Variables.launcherMode === "emoji") loadEmojis();
                if (Variables.launcherMode === "nerdfont") loadNerdIcons();
            } else {
                searchInput.needsInitialFocus = false;
                searchInput.text = "";
                resultsModel.clear();
                Variables.launcherMode = Variables.settingsOpen ? "settings" : "apps";
                root.searchMode = Variables.launcherMode;
                Variables.wallpaperPicker = false;
                root.allEmojis = [];
                root.allNerdIcons = [];
            }
        }
    }
}
