import QtQuick
import QtQuick.Layouts
import QtCore
import Quickshell
import Qt.labs.folderlistmodel
import Quickshell.Io
import Quickshell.Widgets
import QtQuick.Shapes
import "../"

Rectangle {
    id: root

    readonly property string homePath: Quickshell.env("HOME")
    readonly property string wallpaperDirectory: homePath + "/Pictures/Wallpapers"
    readonly property string colorCachePath: homePath + "/.cache/quickshell/wallpaper_colors_v1.json"
    readonly property string previewScript: homePath + "/.config/scripts/theme/theme-preview.sh"
    readonly property string syncScript: homePath + "/.config/scripts/theme/theme-sync.sh"
    readonly property string txtDir: Quickshell.env("HOME") + "/.config/wallpaper/wallpaper.txt"

    property bool isApplying: false
    property string currentAppliedWallpaper: ""

    property int scrollSpeed: 250

    // Color sorting & selection state
    property string sortMode: "random"       // "random" | "color"
    property string selectedColor: ""        // "" (all) | color option id
    property bool colorIndexing: false
    property var colorMetadata: ({})
    property var colorCounts: ({})

    readonly property real colorMenuExtensionHeight: Variables.scaled(48)
    readonly property real menuExtensionHeight: colorMenuExtensionHeight
    readonly property bool hasActiveColorFilter: sortMode !== "random" || selectedColor !== ""

    readonly property var sortOptions: [
        { id: "random", label: "Shuffle", icon: "" },
        { id: "color", label: "Color", icon: "󰏘" }
    ]

    readonly property var colorOptions: [
        { id: "", label: "All", swatch: "transparent", centerHue: -1 },
        { id: "red", label: "Red", swatch: "#E05A5A", centerHue: 0 },
        { id: "orange", label: "Orange", swatch: "#E08A4B", centerHue: 28 },
        { id: "yellow", label: "Yellow", swatch: "#E0C855", centerHue: 55 },
        { id: "green", label: "Green", swatch: "#5EBF73", centerHue: 115 },
        { id: "cyan", label: "Cyan", swatch: "#52BFB8", centerHue: 175 },
        { id: "blue", label: "Blue", swatch: "#5A8BE0", centerHue: 220 },
        { id: "purple", label: "Purple", swatch: "#9B6EE0", centerHue: 272 },
        { id: "pink", label: "Pink", swatch: "#DF6EB0", centerHue: 320 },
        { id: "mono", label: "Black", swatch: "#121318", centerHue: -1 }
    ]

    readonly property string colorIndexerScript: [
        "import colorsys, json, os, sys",
        "from PIL import Image",
        "wall_dir, cache_path = sys.argv[1], sys.argv[2]",
        "EXTS = {'.png', '.jpg', '.jpeg', '.webp'}",
        "BUCKETS = ['red', 'orange', 'yellow', 'green', 'cyan', 'blue', 'purple', 'pink']",
        "def hue_bucket(h):",
        "    if h >= 345.0 or h < 18.0: return 'red'",
        "    if h < 42.0: return 'orange'",
        "    if h < 72.0: return 'yellow'",
        "    if h < 155.0: return 'green'",
        "    if h < 195.0: return 'cyan'",
        "    if h < 252.0: return 'blue'",
        "    if h < 295.0: return 'purple'",
        "    return 'pink'",
        "def analyze(path):",
        "    with Image.open(path) as img:",
        "        img = img.convert('RGB')",
        "        img.thumbnail((48, 48), Image.Resampling.BILINEAR)",
        "        pixels = list(img.getdata())",
        "    n = len(pixels)",
        "    if n == 0:",
        "        return {'hue': -1.0, 'sat': 0.0, 'val': 0.5, 'bucket': 'mono', 'buckets': ['mono'], 'hex': '#808080'}",
        "    bins = [0.0] * 36",
        "    brgb = [[0.0, 0.0, 0.0] for _ in range(36)]",
        "    bw = {b: 0.0 for b in BUCKETS}",
        "    cw = 0.0; tl = 0.0; ts = 0.0",
        "    for r, g, b in pixels:",
        "        rf, gf, bf = r / 255.0, g / 255.0, b / 255.0",
        "        h, s, v = colorsys.rgb_to_hsv(rf, gf, bf)",
        "        tl += 0.2126 * rf + 0.7152 * gf + 0.0722 * bf",
        "        ts += s",
        "        if s >= 0.14 and v >= 0.08:",
        "            w = (s ** 1.35) * (0.25 + 0.75 * min(1.0, v * 1.4))",
        "            hd = h * 360.0",
        "            bi = int(hd // 10.0) % 36",
        "            bins[bi] += w",
        "            brgb[bi][0] += r * w; brgb[bi][1] += g * w; brgb[bi][2] += b * w",
        "            cw += w",
        "            bw[hue_bucket(hd)] += w",
        "    al = tl / n; asat = ts / n",
        "    if cw < 1e-6 or (cw / n) < 0.035 or asat < 0.11:",
        "        gv = int(round(al * 255))",
        "        return {'hue': -1.0, 'sat': round(asat, 4), 'val': round(al, 4), 'bucket': 'mono', 'buckets': ['mono'], 'hex': f'#{gv:02x}{gv:02x}{gv:02x}'}",
        "    sm = [0.25 * bins[(i - 1) % 36] + 0.5 * bins[i] + 0.25 * bins[(i + 1) % 36] for i in range(36)]",
        "    pk = max(range(36), key=lambda i: sm[i])",
        "    sw = sr = sg = sb = 0.0",
        "    for off in (-2, -1, 0, 1, 2):",
        "        idx = (pk + off) % 36",
        "        w = bins[idx]; sw += w",
        "        sr += brgb[idx][0]; sg += brgb[idx][1]; sb += brgb[idx][2]",
        "    if sw > 0:",
        "        ar, ag, ab = sr / sw / 255.0, sg / sw / 255.0, sb / sw / 255.0",
        "        dh, _, _ = colorsys.rgb_to_hsv(ar, ag, ab)",
        "        hue = round(dh * 360.0, 2)",
        "        hx = f'#{int(round(ar*255)):02x}{int(round(ag*255)):02x}{int(round(ab*255)):02x}'",
        "    else:",
        "        hue = pk * 10.0 + 5.0; hx = '#808080'",
        "    pb = hue_bucket(hue)",
        "    bs = [pb] + [b for b in BUCKETS if b != pb and cw > 0 and (bw[b] / cw) >= 0.24]",
        "    return {'hue': hue, 'sat': round(asat, 4), 'val': round(al, 4), 'bucket': pb, 'buckets': bs, 'hex': hx}",
        "cache = {}",
        "try:",
        "    with open(cache_path, 'r') as f: cache = json.load(f)",
        "except Exception: cache = {}",
        "out = {}; changed = False",
        "if os.path.isdir(wall_dir):",
        "    for name in sorted(os.listdir(wall_dir)):",
        "        ext = os.path.splitext(name)[1].lower()",
        "        if ext not in EXTS: continue",
        "        p = os.path.join(wall_dir, name)",
        "        if not os.path.isfile(p): continue",
        "        try:",
        "            st = os.stat(p)",
        "            prev = cache.get(p)",
        "            if prev and prev.get('mtime') == st.st_mtime and prev.get('size') == st.st_size:",
        "                out[p] = prev",
        "            else:",
        "                info = analyze(p)",
        "                info['mtime'] = st.st_mtime; info['size'] = st.st_size",
        "                out[p] = info; changed = True",
        "        except Exception:",
        "            pass",
        "if changed or set(out.keys()) != set(cache.keys()):",
        "    try:",
        "        os.makedirs(os.path.dirname(cache_path), exist_ok=True)",
        "        with open(cache_path, 'w') as f: json.dump(out, f)",
        "    except Exception: pass",
        "print(json.dumps(out))"
    ].join("\n")

    implicitWidth: Variables.wallpaperPickerWidth
    implicitHeight: Variables.wallpaperPicker ? Variables.wallpaperPickerHeight + menuExtensionHeight : 0
    color: Variables.uiColor
    topLeftRadius: Variables.radius
    topRightRadius: Variables.radius

    Behavior on implicitHeight {
        NumberAnimation { duration: Variables.animationDurationUI; easing.type: Variables.animationTypeUI }
    }

    Component.onCompleted: {
        wallpaperList.forceActiveFocus();
    }

    onActiveFocusChanged: {
        if (activeFocus) {
            wallpaperList.forceActiveFocus();
        }
    }

    function localPath(fileUrl) {
        var path = String(fileUrl || "");
        if (path.indexOf("file://") === 0)
            path = path.substring(7);
        try {
            return decodeURIComponent(path);
        } catch (error) {
            return path;
        }
    }

    function previewCurrentWallpaper() {
        if (!Variables.wallpaperPicker || !Variables.wallpaperPreviewEnabled || !wallpaperList.currentItem)
            return;

        Variables.previewPath = wallpaperList.currentItem.imagePath;
        previewTimer.restart();
    }

    function colorOptionById(colorId) {
        for (var i = 0; i < colorOptions.length; i++) {
            if (colorOptions[i].id === colorId)
                return colorOptions[i];
        }
        return colorOptions[0];
    }

    function sortOptionById(modeId) {
        for (var i = 0; i < sortOptions.length; i++) {
            if (sortOptions[i].id === modeId)
                return sortOptions[i];
        }
        return sortOptions[0];
    }

    function colorInfoFor(fileUrl) {
        var path = localPath(fileUrl);
        return colorMetadata[path] || { hue: -1, sat: 0, val: 0.5, bucket: "mono", buckets: ["mono"], hex: "#808080" };
    }

    function matchesSelectedColor(info, colorId) {
        if (!colorId || colorId === "")
            return true;
        if (info.bucket === colorId)
            return true;
        return Array.isArray(info.buckets) && info.buckets.indexOf(colorId) !== -1;
    }

    function recomputeColorCounts() {
        var counts = { "": folderModel.count };
        for (var i = 1; i < colorOptions.length; i++) {
            counts[colorOptions[i].id] = 0;
        }
        if (folderModel.status === FolderListModel.Ready) {
            for (var j = 0; j < folderModel.count; j++) {
                var info = colorInfoFor(folderModel.get(j, "fileUrl"));
                for (var k = 1; k < colorOptions.length; k++) {
                    var cid = colorOptions[k].id;
                    if (matchesSelectedColor(info, cid)) {
                        counts[cid] = (counts[cid] || 0) + 1;
                    }
                }
            }
        }
        colorCounts = counts;
    }

    function ensureColorIndex() {
        if (colorIndexing || folderModel.status !== FolderListModel.Ready || folderModel.count === 0)
            return;
        colorIndexing = true;
        colorIndexProcess.command = ["python3", "-c", colorIndexerScript, wallpaperDirectory, colorCachePath];
        colorIndexProcess.running = true;
    }

    function setSortMode(mode) {
        if (sortMode === mode) {
            if (mode === "random")
                applyWallpaperOrder();
            return;
        }
        sortMode = mode;
        ensureColorIndex();
        applyWallpaperOrder();
    }

    function cycleSortMode() {
        setSortMode(sortMode === "random" ? "color" : "random");
    }

    function autoApplyRandomWallpaper() {
        if (!Variables.wallpaperAutoShuffleEnabled || folderModel.status !== FolderListModel.Ready || folderModel.count === 0)
            return;
        if (Variables.wallpaperPicker || applyProcess.running || autoApplyProcess.running)
            return;

        var candidates = [];
        for (var i = 0; i < folderModel.count; i++) {
            var p = localPath(folderModel.get(i, "fileUrl"));
            if (folderModel.count <= 1 || p !== root.currentAppliedWallpaper)
                candidates.push(p);
        }
        if (candidates.length === 0)
            return;

        var chosen = candidates[Math.floor(Math.random() * candidates.length)];
        root.currentAppliedWallpaper = chosen;
        autoApplyProcess.command = [
            "/bin/bash",
            "-c",
            "setsid \"$1\" \"$2\" >/dev/null 2>&1 &",
            "wallpaper-auto",
            root.syncScript,
            chosen
        ];
        autoApplyProcess.running = true;
    }

    function selectColorFilter(colorId) {
        selectedColor = (selectedColor === colorId && colorId !== "") ? "" : colorId;
        ensureColorIndex();
        applyWallpaperOrder();
    }

    function applyWallpaperOrder() {
        if (folderModel.status !== FolderListModel.Ready) return;

        var tempArray = [];
        for (var i = 0; i < folderModel.count; i++) {
            var urlStr = folderModel.get(i, "fileUrl").toString();
            var info = colorInfoFor(urlStr);
            if (!matchesSelectedColor(info, selectedColor))
                continue;
            tempArray.push({
                "filePath": urlStr,
                "meta": info
            });
        }

        if (sortMode === "random") {
            for (var j = tempArray.length - 1; j > 0; j--) {
                var k = Math.floor(Math.random() * (j + 1));
                var temp = tempArray[j];
                tempArray[j] = tempArray[k];
                tempArray[k] = temp;
            }
        } else if (sortMode === "color") {
            var filterOption = colorOptionById(selectedColor);
            var targetHue = filterOption.centerHue;
            tempArray.sort(function(a, b) {
                var ma = a.meta;
                var mb = b.meta;

                if (selectedColor !== "" && selectedColor !== "mono") {
                    var aPrim = ma.bucket === selectedColor ? 0 : 1;
                    var bPrim = mb.bucket === selectedColor ? 0 : 1;
                    if (aPrim !== bPrim)
                        return aPrim - bPrim;
                }

                var aChromatic = ma.hue >= 0;
                var bChromatic = mb.hue >= 0;
                if (aChromatic !== bChromatic)
                    return aChromatic ? -1 : 1;

                if (aChromatic && bChromatic) {
                    if (targetHue >= 0) {
                        var da = Math.abs(ma.hue - targetHue);
                        if (da > 180) da = 360 - da;
                        var db = Math.abs(mb.hue - targetHue);
                        if (db > 180) db = 360 - db;
                        if (Math.abs(da - db) > 3)
                            return da - db;
                    } else {
                        var ha = ma.hue;
                        var hb = mb.hue;
                        if (Math.abs(ha - hb) > 4)
                            return ha - hb;
                    }
                    if (Math.abs(ma.val - mb.val) > 0.02)
                        return ma.val - mb.val;
                } else {
                    if (Math.abs(ma.val - mb.val) > 0.01)
                        return ma.val - mb.val;
                }
                return a.filePath.localeCompare(b.filePath);
            });
        }

        shuffledModel.clear();
        for (var n = 0; n < tempArray.length; n++) {
            shuffledModel.append({ "filePath": tempArray[n].filePath });
        }

        if (shuffledModel.count > 0) {
            wallpaperList.currentIndex = (sortMode === "random")
                ? Math.floor(Math.random() * shuffledModel.count)
                : 0;
            root.previewCurrentWallpaper();
        } else {
            wallpaperList.currentIndex = -1;
        }
    }

    function shuffleWallpapers() {
        applyWallpaperOrder();
    }

    Process {
        id: previewProcess
    }

    Process {
        id: applyProcess
    }

    Process {
        id: autoApplyProcess
    }

    Process {
        id: colorIndexProcess
        stdout: StdioCollector {
            onStreamFinished: {
                root.colorIndexing = false;
                var txt = this.text.trim();
                if (txt.length > 0) {
                    try {
                        root.colorMetadata = JSON.parse(txt);
                        root.recomputeColorCounts();
                        if (root.hasActiveColorFilter) {
                            root.applyWallpaperOrder();
                        }
                    } catch (e) {
                        console.warn("WallpaperPicker: failed to parse color index:", e);
                    }
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0)
                root.colorIndexing = false;
        }
    }

    FolderListModel {
        id: folderModel
        folder: "file://" + root.wallpaperDirectory
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
        showDirs: false

        onStatusChanged: {
            if (status === FolderListModel.Ready) {
                root.shuffleWallpapers();
                root.recomputeColorCounts();
                root.ensureColorIndex();
            }
        }

        onCountChanged: {
            if (status === FolderListModel.Ready) {
                root.recomputeColorCounts();
                root.ensureColorIndex();
            }
        }
    }

    ListModel {
        id: shuffledModel
    }

    Process {
        id: imagePath
        command: ["cat", txtDir]
        running: true 
        
        stdout: StdioCollector {
            onStreamFinished: {
                var trimmed = this.text.trim();
                root.currentAppliedWallpaper = trimmed;
                lockScreen.currentWallpaper = "file://" + trimmed;
            }
        }
    }

    Shape {
        id: bottomLeftConcave
        readonly property real cornerSize: Math.max(0, Math.min(Variables.radius, Math.min(parent.width, parent.height)))
        visible: cornerSize > 0
        width: cornerSize
        height: cornerSize
        anchors.bottom: parent.bottom
        anchors.right: parent.left
        anchors.bottomMargin: Variables.borderWidth * 4

        ShapePath {
            fillColor: Variables.uiColor
            strokeWidth: 0

            PathMove { x: bottomLeftConcave.cornerSize; y: bottomLeftConcave.cornerSize }
            PathLine { x: bottomLeftConcave.cornerSize; y: 0 }
            PathArc {
                x: 0; y: bottomLeftConcave.cornerSize
                radiusX: bottomLeftConcave.cornerSize
                radiusY: bottomLeftConcave.cornerSize
                direction: PathArc.Clockwise
            }
            PathLine { x: bottomLeftConcave.cornerSize; y: bottomLeftConcave.cornerSize }
        }
    }

    Shape {
        id: bottomRightConcave
        readonly property real cornerSize: Math.max(0, Math.min(Variables.radius, Math.min(parent.width, parent.height)))
        visible: cornerSize > 0
        width: cornerSize
        height: cornerSize
        anchors.bottom: parent.bottom
        anchors.left: parent.right
        anchors.bottomMargin: Variables.borderWidth * 4

        ShapePath {
            fillColor: Variables.uiColor
            strokeWidth: 0

            PathMove { x: 0; y: bottomRightConcave.cornerSize }
            PathLine { x: 0; y: 0 }
            PathArc {
                x: bottomRightConcave.cornerSize; y: bottomRightConcave.cornerSize
                radiusX: bottomRightConcave.cornerSize
                radiusY: bottomRightConcave.cornerSize
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: bottomRightConcave.cornerSize }
        }
    }

    PathView {
        id: wallpaperList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Variables.spacing
        anchors.rightMargin: Variables.spacing
        anchors.bottomMargin: Variables.spacing * 2
        height: Variables.wallpaperPickerHeight - Variables.spacing * 2
        focus: true
        clip: true
        interactive: true
        model: shuffledModel
        currentIndex: -1
        pathItemCount: 7 
        
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightMoveDuration: root.scrollSpeed

        path: Path {
            startX: -wallpaperList.width / 2
            startY: wallpaperList.height / 2

            PathLine {
                x: wallpaperList.width * 1.5
                y: wallpaperList.height / 2
            }
        }

        WheelHandler {
            onWheel: (event) => {
                if (event.angleDelta.y > 0 || event.angleDelta.x < 0) {
                    wallpaperList.decrementCurrentIndex();
                } else if (event.angleDelta.y < 0 || event.angleDelta.x > 0) {
                    wallpaperList.incrementCurrentIndex();
                }
            }
        }

        Keys.onLeftPressed: decrementCurrentIndex()
        Keys.onRightPressed: incrementCurrentIndex()
        Keys.onUpPressed: decrementCurrentIndex()
        Keys.onDownPressed: incrementCurrentIndex()
        Keys.onEscapePressed: {
            Variables.wallpaperPicker = false;
            Variables.launcherOpen = false;
        }

        onCurrentItemChanged: root.previewCurrentWallpaper()
        
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_S) {
                root.cycleSortMode();
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                if (!currentItem || !currentItem.imagePath || applyProcess.running)
                    return;

                root.currentAppliedWallpaper = currentItem.imagePath;
                previewProcess.running = false;
                applyProcess.command = [
                    "/bin/bash",
                    "-c",
                    "setsid \"" + root.syncScript + "\" \"" + currentItem.imagePath + "\" >/dev/null 2>&1 &"
                ]
                applyProcess.running = true;
                
                root.isApplying = true;
                Variables.wallpaperPicker = false;
                Variables.launcherOpen = false;
                
                wallpaperTimer.start();
                event.accepted = true;
            }
        }

        delegate: Item {
            id: delegateRoot

            required property string filePath
            required property int index

            property string imagePath: root.localPath(filePath)

            readonly property int totalItems: PathView.view ? PathView.view.count : 1
            
            readonly property int signedDistance: {
                if (!PathView.view) return 0;
                var diff = index - PathView.view.currentIndex;
                var half = Math.floor(totalItems / 2);
                if (diff > half) diff -= totalItems;
                else if (diff < -half) diff += totalItems;
                return diff;
            }
            
            readonly property int distance: Math.abs(signedDistance)

            readonly property real itemOffsetX: {
                if (signedDistance <= -2) return Variables.wallpaperItemOffset;
                if (signedDistance >= 2) return -Variables.wallpaperItemOffset;
                return 0;                             
            }

            readonly property real itemScale: {
                if (distance === 0) return 1.1;
                if (distance === 1) return 0.80;    
                return 0.70;                           
            }

            readonly property real itemOpacity: {
                if (distance === 0) return 1.0;     
                if (distance === 1) return 0.60;     
                return 0.20;                          
            }

            width: Variables.wallpaperCardWidth
            height: PathView.view.height
            z: distance === 0 ? 20 : (distance === 1 ? 10 : 0)

            Rectangle {
                id: scrollList
                
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: delegateRoot.itemOffsetX
                
                width: parent.width
                height: parent.height - Variables.wallpaperCardInset
                
                scale: delegateRoot.itemScale

                Behavior on anchors.horizontalCenterOffset {
                    NumberAnimation {
                        duration: root.scrollSpeed
                        easing.type: easing.InOutQuad
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: root.scrollSpeed
                        easing.type: easing.InOutQuad
                    }
                }

                color: "transparent"
                border.width: 0 
                radius: Variables.radius
                clip: true

                ClippingWrapperRectangle {
                    anchors.fill: parent
                    anchors.margins: Variables.wallpaperCardMargin
                    radius: Variables.radius
                    color: Variables.uiColor

                    Image {
                        anchors.fill: parent
                        source: filePath
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        
                        opacity: delegateRoot.itemOpacity

                        sourceSize.width: Variables.wallpaperCardWidth
                        sourceSize.height: Variables.wallpaperCardHeight

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Variables.animationDurationUI / 1.5
                                easing.type: Variables.animationTypeUI
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: selectionBorder
        
        anchors.centerIn: wallpaperList
        width: Variables.wallpaperCardWidth
        height: wallpaperList.height - Variables.wallpaperCardInset
        
        scale: 1.1 
        
        color: "transparent"
        border.color: Variables.borderColor
        border.width: Variables.borderWidth * 2
        radius: Variables.radius
        z: 30
        visible: (Variables.wallpaperPicker || root.parent.searchMode === "wallpaper") && wallpaperList.count > 0
    }

    Rectangle {
        id: emptyFilterCard
        anchors.centerIn: wallpaperList
        z: 35
        visible: Variables.wallpaperPicker && folderModel.status === FolderListModel.Ready && wallpaperList.count === 0
        width: emptyRow.implicitWidth + Variables.spacing * 2
        height: emptyRow.implicitHeight + Variables.spacing * 1.4
        radius: Variables.radius
        color: Variables.uiColor
        border.color: Variables.borderColor
        border.width: Variables.borderWidth

        RowLayout {
            id: emptyRow
            anchors.centerIn: parent
            spacing: Variables.spacing

            Text {
                text: "No wallpapers match " + root.colorOptionById(root.selectedColor).label
                color: Variables.textColor
                font.pixelSize: Variables.fontSize * 0.85
                font.weight: Font.DemiBold
            }

            Rectangle {
                Layout.preferredWidth: resetEmptyText.implicitWidth + Variables.spacing * 1.2
                Layout.preferredHeight: Variables.scaled(26)
                radius: height / 2
                color: resetEmptyMouse.containsMouse ? Variables.iconColor : "transparent"
                border.color: Variables.iconColor
                border.width: Variables.borderWidth

                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    id: resetEmptyText
                    anchors.centerIn: parent
                    text: "Reset"
                    color: resetEmptyMouse.containsMouse ? Variables.uiColor : Variables.iconColor
                    font.pixelSize: Variables.fontSize * 0.78
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: resetEmptyMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectColorFilter("")
                }
            }
        }
    }

    Item {
        id: colorMenuExtension

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: wallpaperList.top
        z: 40
        clip: true
        visible: Variables.wallpaperPicker

        RowLayout {
            id: menuRow
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Variables.spacing
            anchors.rightMargin: Variables.spacing
            spacing: Variables.spacing * 0.45

            RowLayout {
                id: countDisplay
                spacing: Variables.spacing * 0.35
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: "󰸉"
                    color: Variables.iconColor
                    font.pixelSize: Variables.fontSize * 0.92
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: root.selectedColor !== ""
                        ? (shuffledModel.count + " / " + folderModel.count + " walls")
                        : (folderModel.count + " wallpapers")
                    color: Variables.textColor
                    font.pixelSize: Variables.fontSize * 0.76
                    font.weight: Font.DemiBold
                    font.features: ({ "tnum": 1 })
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            Item { Layout.fillWidth: true }

            RowLayout {
                spacing: Variables.spacing * 0.4
                Layout.alignment: Qt.AlignVCenter

                Repeater {
                    model: root.sortOptions

                    Rectangle {
                        id: sortPill
                        readonly property bool isActive: root.sortMode === modelData.id

                        Layout.preferredWidth: sortPillRow.implicitWidth + Variables.spacing * 0.95
                        Layout.preferredHeight: Variables.scaled(28)
                        radius: height / 2
                        color: isActive
                            ? Variables.iconColor
                            : (sortMouse.containsMouse ? Qt.rgba(Variables.borderColor.r, Variables.borderColor.g, Variables.borderColor.b, 0.25) : "transparent")
                        border.color: isActive
                            ? Variables.iconColor
                            : (sortMouse.containsMouse ? Variables.iconColor : Qt.rgba(Variables.borderColor.r, Variables.borderColor.g, Variables.borderColor.b, 0.45))
                        border.width: Variables.borderWidth
                        scale: sortMouse.pressed ? 0.94 : 1.0

                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on border.color { ColorAnimation { duration: 140 } }
                        Behavior on scale { NumberAnimation { duration: 100 } }

                        RowLayout {
                            id: sortPillRow
                            anchors.centerIn: parent
                            spacing: Variables.spacing * 0.35

                            Text {
                                text: modelData.icon
                                color: sortPill.isActive ? Variables.uiColor : Variables.iconColor
                                font.pixelSize: Variables.fontSize * 0.78
                                Layout.alignment: Qt.AlignVCenter

                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            Text {
                                text: modelData.label
                                color: sortPill.isActive ? Variables.uiColor : Variables.textColor
                                font.pixelSize: Variables.fontSize * 0.74
                                font.weight: Font.DemiBold
                                Layout.alignment: Qt.AlignVCenter

                                Behavior on color { ColorAnimation { duration: 140 } }
                            }
                        }

                        MouseArea {
                            id: sortMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setSortMode(modelData.id)
                        }
                    }
                }
            }

            RowLayout {
                spacing: Variables.scaled(4)
                Layout.alignment: Qt.AlignVCenter

                Repeater {
                    model: root.colorOptions

                    Item {
                        id: swatchSlot

                        readonly property bool isAll: modelData.id === ""
                        readonly property bool isSelected: root.selectedColor === modelData.id
                        readonly property int matchCount: {
                            if (Object.keys(root.colorMetadata).length === 0)
                                return -1;
                            var c = root.colorCounts[modelData.id];
                            return c === undefined ? -1 : c;
                        }
                        readonly property bool isAvailable: isAll || matchCount !== 0

                        Layout.preferredWidth: isAll ? Variables.scaled(32) : Variables.scaled(20)
                        Layout.preferredHeight: Variables.scaled(20)

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: swatchSlot.isAll
                                ? (swatchSlot.isSelected ? Variables.iconColor : "transparent")
                                : modelData.swatch
                            border.color: swatchSlot.isSelected
                                ? (swatchSlot.isAll ? Variables.iconColor : Variables.textColor)
                                : (swatchMouse.containsMouse && swatchSlot.isAvailable ? Variables.iconColor : Variables.borderColor)
                            border.width: swatchSlot.isSelected ? Variables.borderWidth : 1
                            opacity: swatchSlot.isAvailable ? 1.0 : 0.25
                            scale: swatchMouse.pressed && swatchSlot.isAvailable
                                ? 0.9
                                : (swatchSlot.isSelected ? 1.12 : (swatchMouse.containsMouse && swatchSlot.isAvailable ? 1.1 : 1.0))

                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            Behavior on border.color { ColorAnimation { duration: 120 } }
                            Behavior on opacity { NumberAnimation { duration: 140 } }

                            Text {
                                visible: swatchSlot.isAll
                                anchors.centerIn: parent
                                text: "All"
                                color: swatchSlot.isSelected ? Variables.uiColor : Variables.textColor
                                font.pixelSize: Variables.fontSize * 0.68
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            id: swatchMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: swatchSlot.isAvailable
                            cursorShape: swatchSlot.isAvailable ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.selectColorFilter(modelData.id)
                        }
                    }
                }
            }

            Rectangle {
                visible: root.hasActiveColorFilter
                Layout.preferredWidth: clearPillText.implicitWidth + Variables.spacing * 0.8
                Layout.preferredHeight: Variables.scaled(22)
                Layout.alignment: Qt.AlignVCenter
                radius: height / 2
                color: clearMouse.containsMouse ? Variables.borderColor : "transparent"
                border.color: Variables.borderColor
                border.width: 1

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    id: clearPillText
                    anchors.centerIn: parent
                    text: "Reset"
                    color: clearMouse.containsMouse ? Variables.uiColor : Variables.textColor
                    font.pixelSize: Variables.fontSize * 0.65
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedColor = "";
                        root.sortMode = "random";
                        root.applyWallpaperOrder();
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                id: autoRotatePill

                readonly property bool isAutoOn: Variables.wallpaperAutoShuffleEnabled
                readonly property int intervalMins: Math.max(1, Math.round(Variables.wallpaperAutoShuffleInterval / 60))

                Layout.preferredWidth: autoRotateRow.implicitWidth + Variables.spacing * 1.1
                Layout.preferredHeight: Variables.scaled(28)
                Layout.alignment: Qt.AlignVCenter
                radius: height / 2
                color: isAutoOn
                    ? Variables.iconColor
                    : (autoRotateMouse.containsMouse ? Qt.rgba(Variables.borderColor.r, Variables.borderColor.g, Variables.borderColor.b, 0.25) : "transparent")
                border.color: isAutoOn
                    ? Variables.iconColor
                    : (autoRotateMouse.containsMouse ? Variables.iconColor : Qt.rgba(Variables.borderColor.r, Variables.borderColor.g, Variables.borderColor.b, 0.45))
                border.width: Variables.borderWidth
                scale: autoRotateMouse.pressed ? 0.94 : 1.0

                Behavior on implicitWidth { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 140 } }
                Behavior on border.color { ColorAnimation { duration: 140 } }
                Behavior on scale { NumberAnimation { duration: 100 } }

                RowLayout {
                    id: autoRotateRow
                    anchors.centerIn: parent
                    spacing: Variables.spacing * 0.35

                    Text {
                        text: "󰑐"
                        color: autoRotatePill.isAutoOn ? Variables.uiColor : Variables.iconColor
                        font.pixelSize: Variables.fontSize * 0.82
                        Layout.alignment: Qt.AlignVCenter

                        Behavior on color { ColorAnimation { duration: 140 } }
                    }

                    Text {
                        text: autoRotatePill.isAutoOn ? ("Auto · " + autoRotatePill.intervalMins + "m") : "Auto"
                        color: autoRotatePill.isAutoOn ? Variables.uiColor : Variables.textColor
                        font.pixelSize: Variables.fontSize * 0.74
                        font.weight: Font.DemiBold
                        Layout.alignment: Qt.AlignVCenter

                        Behavior on color { ColorAnimation { duration: 140 } }
                    }
                }

                MouseArea {
                    id: autoRotateMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Variables.wallpaperAutoShuffleEnabled = !Variables.wallpaperAutoShuffleEnabled
                }
            }
        }
    }

    Connections {
        target: Variables

        function onWallpaperPickerChanged() {
            if (!Variables.wallpaperPicker) {
                if (root.isApplying) {
                    root.isApplying = false;
                } else if (Variables.wallpaperPreviewEnabled) {
                    previewProcess.running = false;
                    previewProcess.command = [
                        "/bin/bash", 
                        "-c", 
                        root.previewScript + " \"$(cat " + root.txtDir + ")\""
                    ];
                    previewProcess.running = true;
                }
                reshuffleTimer.start();
            } else {
                reshuffleTimer.stop();
                root.ensureColorIndex();
                initialPreviewTimer.restart();
            }
        }

        function onWallpaperAutoShuffleIntervalChanged() {
            if (Variables.wallpaperAutoShuffleEnabled && folderModel.status === FolderListModel.Ready && folderModel.count > 0)
                autoRotateTimer.restart();
        }
    }

    Timer {
        id: focusEnsureTimer
        interval: 50
        repeat: true
        running: Variables.wallpaperPicker && !wallpaperList.activeFocus
        onTriggered: wallpaperList.forceActiveFocus()
    }

    Timer {
        id: autoRotateTimer
        interval: Math.max(60000, Variables.wallpaperAutoShuffleInterval * 1000)
        running: Variables.wallpaperAutoShuffleEnabled && folderModel.status === FolderListModel.Ready && folderModel.count > 0
        repeat: true
        onTriggered: root.autoApplyRandomWallpaper()
    }

    Timer {
        id: wallpaperTimer
        interval: Variables.animationDurationUI / 2
        running: false
        repeat: false
        triggeredOnStart: false
        onTriggered: Variables.wallpaperPreview = false
    }

    Timer {
        id: previewTimer
        interval: 100
        repeat: false

        onTriggered: {
            if (!Variables.wallpaperPreviewEnabled || !wallpaperList.currentItem)
                return;

            previewProcess.running = false;
            previewProcess.command = ["/bin/bash", root.previewScript, wallpaperList.currentItem.imagePath];
            previewProcess.running = true;
        }
    }

    Timer {
        id: reshuffleTimer
        interval: Variables.animationDurationUI / 2
        repeat: false
        onTriggered: {
            root.sortMode = "random";
            root.selectedColor = "";
            root.shuffleWallpapers();
        }
    }

    Timer {
        id: initialPreviewTimer
        interval: 50
        repeat: false
        onTriggered: {
            root.previewCurrentWallpaper();
        }
    }
}
