import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick.Effects
import "../Services"
import "../"   
import "../Modules"   
            
RowLayout {
    id: mpris

    property var activePlayer: null

    property var lyricLines: []
    property bool lyricsSynced: false
    property bool lyricsLoading: false
    property string lyricsStatus: ""
    property int currentLyricIndex: -1
    property int lyricsRequestId: 0
    property var lyricsCache: ({})
    property real currentPosition: 0
    property real reportedPosition: 0
    property real reportedAt: 0
    property bool progressSnap: false

    readonly property bool playerIsPlaying: Boolean(activePlayer && activePlayer.isPlaying)

    component CrossfadeImage: Item {
        id: crossfadeRoot

        property string source
        property int duration: 300
        property int fillMode: Image.PreserveAspectCrop

        Component.onCompleted: {
            if (frontImage.source !== source) {
                frontImage.source = source;
                frontImage.opacity = source !== "" ? 1 : 0;
            }
        }

        onSourceChanged: {
            if (source === frontImage.source)
                return;
            if (source === "" || frontImage.source === "") {
                fadeIn.stop();
                backImage.source = "";
                frontImage.opacity = source === "" ? 0 : 1;
                frontImage.source = source;
                return;
            }
            backImage.source = frontImage.source;
            frontImage.opacity = 0;
            frontImage.source = source;
            fadeIn.restart();
        }

        Image {
            id: backImage

            anchors.fill: parent
            fillMode: crossfadeRoot.fillMode
            opacity: frontImage.opacity < 1 ? 1 : 0
            visible: opacity > 0
        }

        Image {
            id: frontImage

            anchors.fill: parent
            fillMode: crossfadeRoot.fillMode
            visible: opacity > 0

            onStatusChanged: {
                if (status === Image.Ready && crossfadeRoot.source !== "" && backImage.source !== "")
                    fadeIn.restart();
            }
        }

        SequentialAnimation {
            id: fadeIn

            PauseAnimation { duration: 16 }
            NumberAnimation {
                target: frontImage
                property: "opacity"
                from: 0
                to: 1
                duration: crossfadeRoot.duration
            }
        }
    }

    function applyPosition(position, snap) {
        progressSnap = snap
        currentPosition = position
        progressSnap = false
    }

    // Samples the player's reported position and dead-reckons in between, so
    // players that rarely push position updates (YouTube in a browser) still
    // get a smoothly advancing progress bar. Large deviations from the
    // interpolated expectation are treated as seeks and snap immediately.
    function samplePosition() {
        const player = mpris.activePlayer
        if (!player) {
            applyPosition(0, true)
            return
        }

        const reported = Number(player.position || 0)
        const expected = mpris.playerIsPlaying
            ? mpris.reportedPosition + (Date.now() - mpris.reportedAt) / 1000
            : mpris.reportedPosition
        const drifted = Math.abs(reported - expected) > 1.5

        if (reported !== mpris.reportedPosition || drifted) {
            mpris.reportedPosition = reported
            mpris.reportedAt = Date.now()
            applyPosition(reported, drifted)
        } else {
            const length = Number(player.length || 0)
            applyPosition(length > 0 ? Math.min(expected, length) : expected, false)
        }
    }

    property bool seeking: false
    property real seekPreview: 0

    readonly property real displayPosition: seeking ? seekPreview : currentPosition

    // Live preview while dragging: updates the shown position without touching
    // the player. commit=true seeks the player and snaps the bar.
    function seekToRatio(ratio, commit) {
        const player = mpris.activePlayer
        const length = player ? Number(player.length || 0) : 0
        if (!player || length <= 0) return

        const target = Math.min(length, Math.max(0, ratio * length))
        if (!commit) {
            seeking = true
            seekPreview = target
            return
        }

        seeking = false
        player.position = target
        applyPosition(target, true)
    }

    function seekToTime(time) {
        const player = mpris.activePlayer
        if (!player) return
        player.position = time
        applyPosition(time, true)
    }

    readonly property bool lyricsVisible: Variables.enableLyrics
        && (lyricsLoading || lyricLines.length > 0 || lyricsSynced)

    function cycleLoopStatus() {
        const player = mpris.activePlayer
        if (!player) return

        if (player.loopState === MprisLoopState.None)
            player.loopState = MprisLoopState.Playlist
        else if (player.loopState === MprisLoopState.Playlist)
            player.loopState = MprisLoopState.Track
        else
            player.loopState = MprisLoopState.None
    }

    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(Number(seconds) || 0))
        const minutes = Math.floor(total / 60)
        const secs = total % 60
        return minutes + ":" + (secs < 10 ? "0" + secs : secs)
    }

    property string lyricTrackKey: {
        const player = mpris.activePlayer
        return player ? `${player.trackArtist || ""}\u0000${player.trackTitle || ""}` : ""
    }

    function resetLyrics(status) {
        lyricLines = []
        lyricsSynced = false
        currentLyricIndex = -1
        lyricsStatus = status
    }

    function updateCurrentLyric() {
        if (!lyricsSynced || lyricLines.length === 0 || !mpris.activePlayer) {
            currentLyricIndex = -1
            return
        }

        const position = Number(mpris.currentPosition || 0)
        
        let low = 0
        let high = lyricLines.length - 1
        let found = -1

        while (low <= high) {
            const middle = Math.floor((low + high) / 2)
            if (position >= lyricLines[middle].time) {
                found = middle
                low = middle + 1
            } else {
                high = middle - 1
            }
        }

        if (currentLyricIndex !== found)
            currentLyricIndex = found
    }

    function parseLyrics(syncedLyrics, plainLyrics) {
        const parsedLines = []
        const syncedText = String(syncedLyrics || "")
        const timestampPattern = /\[(\d+):(\d+(?:\.\d+)?)\]/g

        syncedText.split(/\r?\n/).forEach(line => {
            const timestamps = []
            let match
            while ((match = timestampPattern.exec(line)) !== null) {
                timestamps.push((Number(match[1]) * 60) + Number(match[2]))
            }
            timestampPattern.lastIndex = 0

            const text = line.replace(/\[\d+:\d+(?:\.\d+)?\]/g, "").trim()
            if (text === "") return
            timestamps.forEach(time => parsedLines.push({ time: time, text: text }))
        })

        if (parsedLines.length > 0) {
            parsedLines.sort((a, b) => a.time - b.time)
            lyricLines = parsedLines
            lyricsSynced = true
            lyricsStatus = ""
        } else {
            const plainLines = String(plainLyrics || "")
                .split(/\r?\n/)
                .map(line => line.trim())
                .filter(line => line !== "")
                .map(line => ({ time: -1, text: line }))

            lyricLines = plainLines
            lyricsSynced = false
            lyricsStatus = plainLines.length > 0 ? "Unsynced lyrics" : "No lyrics found"
        }
        updateCurrentLyric()
    }

    function fetchLyrics() {
        const player = mpris.activePlayer
        const requestId = ++lyricsRequestId
        const artist = player ? String(player.trackArtist || "").trim() : ""
        const title = player ? String(player.trackTitle || "").trim() : ""
        const cacheKey = `${artist}\u0000${title}`

        if (!Variables.enableLyrics || !Variables.expandedState) return

        if (!artist || !title) {
            lyricsLoading = false
            resetLyrics("No lyrics available")
            return
        }

        if (Object.prototype.hasOwnProperty.call(mpris.lyricsCache, cacheKey)) {
            const cached = mpris.lyricsCache[cacheKey]
            mpris.parseLyrics(cached.syncedLyrics, cached.plainLyrics)
            return
        }

        lyricsLoading = true
        resetLyrics("Loading lyrics…")

        const params = `artist_name=${encodeURIComponent(artist)}&track_name=${encodeURIComponent(title)}`

        function requestLyrics(url, isSearchFallback) {
            const request = new XMLHttpRequest()
            request.timeout = 10000
            request.onreadystatechange = function() {
                if (request.readyState !== 4 || requestId !== lyricsRequestId) return
                if (request.status === 404 && !isSearchFallback) {
                    requestLyrics(`https://lrclib.net/api/search?${params}`, true)
                    return
                }

                lyricsLoading = false
                if (request.status < 200 || request.status >= 300) {
                    resetLyrics("Could not load lyrics")
                    return
                }

                try {
                    const response = JSON.parse(request.responseText)
                    const lyrics = isSearchFallback && Array.isArray(response) ? response[0] : response
                    if (!lyrics) {
                        resetLyrics("No lyrics found")
                        return
                    }
                    mpris.lyricsCache[cacheKey] = {
                        syncedLyrics: lyrics.syncedLyrics || "",
                        plainLyrics: lyrics.plainLyrics || ""
                    }
                    parseLyrics(lyrics.syncedLyrics, lyrics.plainLyrics)
                } catch (error) {
                    resetLyrics("Could not read lyrics")
                }
            }
            request.onerror = function() {
                if (requestId === lyricsRequestId) {
                    lyricsLoading = false
                    resetLyrics("Lyrics network error")
                }
            }
            request.ontimeout = function() {
                if (requestId === lyricsRequestId) {
                    lyricsLoading = false
                    resetLyrics("Lyrics request timed out")
                }
            }
            request.open("GET", url)
            request.setRequestHeader("Accept", "application/json")
            request.send()
        }

        requestLyrics(`https://lrclib.net/api/get?${params}`, false)
    }

    onLyricTrackKeyChanged: lyricsFetchTimer.restart()
    onActivePlayerChanged: lyricsFetchTimer.restart()

    Component.onCompleted: lyricsFetchTimer.start()

    Timer {
        id: lyricsFetchTimer
        interval: 100
        repeat: false
        onTriggered: mpris.fetchLyrics()
    }

    Timer {
        id: uiUpdateTimer
        interval: 250
        running: Variables.expandedState && mpris.activePlayer !== null
        repeat: true
        onTriggered: {
            mpris.samplePosition()
            if (Variables.enableLyrics && mpris.lyricsSynced && mpris.lyricLines.length > 0) {
                mpris.updateCurrentLyric()
            }
        }
    }

    Timer {
        id: lyricsRetryTimer
        interval: 10000 
        running: Variables.enableLyrics && Variables.expandedState && mpris.activePlayer !== null && mpris.lyricLines.length === 0 && !mpris.lyricsLoading
        repeat: true
        
        onTriggered: {
            if (mpris.lyricsStatus === "Could not load lyrics"
                    || mpris.lyricsStatus === "Lyrics network error"
                    || mpris.lyricsStatus === "Lyrics request timed out") {
                mpris.fetchLyrics()
            }
        }
    }

    Connections {
        target: mpris.activePlayer
        ignoreUnknownSignals: true

        function onTrackTitleChanged() {
            lyricsFetchTimer.restart()
            mpris.reportedPosition = 0
            mpris.reportedAt = Date.now()
            mpris.applyPosition(0, true)
        }
        function onTrackArtistChanged() { lyricsFetchTimer.restart() }
        function onPositionChanged() { mpris.samplePosition() }
    }

    Connections {
        target: Variables

        function onExpandedStateChanged() {
            if (Variables.expandedState) {
                lyricsFetchTimer.restart()
                if (mpris.activePlayer) mpris.samplePosition()
                mpris.updateCurrentLyric()
            }
        }

        function onEnableLyricsChanged() {
            if (Variables.enableLyrics && Variables.expandedState) {
                lyricsFetchTimer.restart()
                mpris.updateCurrentLyric()
            } else if (!Variables.enableLyrics) {
                lyricsFetchTimer.stop()
            }
        }
    }

    ClippingWrapperRectangle{
        id: musicIcon

        Layout.topMargin: -(Variables.topMargin)
        Layout.preferredHeight: visible ? Variables.imgHeight : 0
        Layout.preferredWidth: visible ? Variables.imgWidth : 0
        radius: Variables.imgRadius

        opacity: Variables.expandedState || Variables.powerMenu || Variables.notifWidget ? 0.0 : 1.0
        visible: !Variables.expandedState && Variables.enableMusicIcon

        Behavior on opacity {
            NumberAnimation { duration: Variables.fadeAnimation }
        }

        CrossfadeImage {
            anchors.fill: parent
            duration: Variables.fadeAnimation
            source: mpris.activePlayer ? (mpris.activePlayer.trackArtUrl || "") : ""
            visible: source != ""
        }

    }

    Loader {
        id: expandedContainerLoader

        active: mpris.activePlayer !== null && Variables.expandedState
        Layout.preferredWidth: Variables.expandedState && active && item ? item.implicitWidth : 0
        Layout.preferredHeight: Variables.expandedState && active && item ? item.implicitHeight : 0

        opacity: Variables.expandedState ? 1.0 : 0.0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: Variables.fadeAnimation }
        }

        sourceComponent: Component {
            Item {
                id: expandedContainer

                readonly property real horizontalPadding: Variables.spacing * 2
                readonly property real verticalPadding: Variables.spacing * 1.25
                readonly property real controlsWidth: Variables.musicArtSize * 2.4
                readonly property real lyricsWidth: Variables.musicArtSize * 1.15
                readonly property real controlsExtraWidth: mpris.lyricsVisible ? 0 : lyricsWidth

                implicitWidth: expandedContent.implicitWidth + (horizontalPadding * 2)
                implicitHeight: Math.max(Variables.musicArtSize, controlsColumn.implicitHeight) + (verticalPadding * 2)

                Rectangle {
                    anchors.fill: parent
                    radius: Variables.radius
                    color: Variables.backgroundColorUI
                    border.color: Variables.borderColor
                    border.width: Variables.borderWidth


                    ClippingWrapperRectangle {
                        anchors.fill: parent
                        anchors.margins: Variables.borderWidth
                        radius: Math.max(0, Variables.radius - Variables.borderWidth)

                        Item {
                            anchors.fill: parent

                            CrossfadeImage {
                                id: blurredBgSource
                                duration: Variables.fadeAnimation
                                source: mpris.activePlayer ? (mpris.activePlayer.trackArtUrl || "") : ""
                                anchors {
                                    fill: parent
                                    margins: -Math.ceil(Variables.musicBlurMax * 0.69)
                                }
                            }

                            MultiEffect {
                                source: blurredBgSource
                                anchors.fill: parent
                                blurEnabled: true
                                blurMax: Variables.musicBlurMax
                                autoPaddingEnabled: false
                                blur: 0.69 //heh nice
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: Variables.borderColor
                                opacity: 0.5
                            }
                        }
                    }
                }

                RowLayout {
                    id: expandedContent

                    anchors.fill: parent
                    anchors.leftMargin: expandedContainer.horizontalPadding
                    anchors.rightMargin: expandedContainer.horizontalPadding
                    anchors.topMargin: expandedContainer.verticalPadding
                    anchors.bottomMargin: expandedContainer.verticalPadding
                    spacing: Variables.spacing * 2

                    ClippingWrapperRectangle {
                        Layout.preferredWidth: Variables.musicArtSize
                        Layout.preferredHeight: Variables.musicArtSize
                        Layout.alignment: Qt.AlignVCenter
                        radius: Variables.imgRadius

                        CrossfadeImage {
                            duration: Variables.fadeAnimation
                            source: mpris.activePlayer ? (mpris.activePlayer.trackArtUrl || "") : ""
                            anchors.fill: parent
                        }
                    }

                    ColumnLayout {
                        id: controlsColumn

                        Layout.preferredWidth: expandedContainer.controlsWidth + expandedContainer.controlsExtraWidth
                        Layout.minimumWidth: Layout.preferredWidth
                        Layout.maximumWidth: Layout.preferredWidth
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Variables.spacing * 0.65

                        Item {
                            id: textContainer

                            Layout.fillWidth: true
                            implicitHeight: metadataHeader.implicitHeight

                            Column {
                                id: metadataHeader
                                width: textContainer.width
                                spacing: Variables.spacing * 0.35

                                Item {
                                    id: titleClip
                                    width: metadataHeader.width
                                    height: trackTitle.implicitHeight
                                    clip: true

                                    onWidthChanged: {
                                        if (marqueeAnim.running) marqueeAnim.restart()
                                    }

                                    Text {
                                        id: trackTitle
                                        x: (titleClip.width > implicitWidth) ? (titleClip.width - implicitWidth) / 2 : 0
                                        text: mpris.activePlayer ? (mpris.activePlayer.trackTitle || "Unknown title") : ""
                                        color: Variables.uiColor
                                        font.weight: Font.DemiBold
                                        font.pixelSize: Variables.fontSize * 1.05
                                        elide: Text.ElideNone

                                        onImplicitWidthChanged: {
                                            if (marqueeAnim.running) marqueeAnim.restart()
                                        }

                                        SequentialAnimation on x {
                                            id: marqueeAnim
                                            running: titleClip.width > 0 && trackTitle.implicitWidth > titleClip.width
                                                && Variables.expandedState === true
                                            loops: Animation.Infinite

                                            PauseAnimation { duration: 1500 }
                                            NumberAnimation {
                                                to: -(trackTitle.implicitWidth - titleClip.width)
                                                duration: 3000
                                            }
                                            PauseAnimation { duration: 1500 }
                                            NumberAnimation { to: 0; duration: 600 }

                                            onRunningChanged: {
                                                if (!running) {
                                                    trackTitle.x = Qt.binding(function() {
                                                        return (titleClip.width > trackTitle.implicitWidth)
                                                            ? (titleClip.width - trackTitle.implicitWidth) / 2 : 0
                                                    })
                                                }
                                            }
                                        }
                                    }
                                }

                                Text {
                                    width: metadataHeader.width
                                    text: mpris.activePlayer ? (mpris.activePlayer.trackArtist || "Unknown artist") : ""
                                    color: Variables.uiColor
                                    opacity: 0.78
                                    font.pixelSize: Variables.fontSize * 0.68
                                    font.weight: Font.Medium
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                }
                            }

                            onWidthChanged: {
                                if (marqueeAnim.running) marqueeAnim.restart()
                            }
                        }

                        RowLayout {
                            Layout.topMargin: Variables.spacing * 0.9
                            Layout.fillWidth: true
                            Layout.preferredHeight: Variables.musicArtSize * 0.42
                            spacing: Variables.spacing * 1.5

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                visible: Variables.mediaShowTime
                                text: mpris.formatTime(mpris.displayPosition)
                                color: Variables.uiColor
                                opacity: 0.7
                                font.pixelSize: Variables.fontSize * 0.7
                                font.weight: Font.Medium
                            }

                            Item {
                                id: visualizerProgressContainer

                                Layout.fillWidth: true
                                Layout.fillHeight: true

                            property real barScale: 0.3
                            property int minBarHeight: Variables.mprisVisualizerMinHeight
                            property int barCount: 30
                            readonly property var audioData: AudioVisualizerService.audioData

                            MouseArea {
                                id: seekArea

                                anchors.fill: parent
                                enabled: mpris.activePlayer && Number(mpris.activePlayer.length || 0) > 0
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                                onPressed: (mouse) => mpris.seekToRatio(mouse.x / width, false)
                                onPositionChanged: (mouse) => {
                                    if (pressed) mpris.seekToRatio(mouse.x / width, false)
                                }
                                onReleased: (mouse) => mpris.seekToRatio(mouse.x / width, true)
                                onCanceled: mpris.seeking = false
                            }

                            Column {
                                id: bgVisualizer
                                anchors.fill: parent
                                spacing: -visualizerProgressContainer.minBarHeight / 1.5

                                Row {
                                    width: parent.width
                                    height: parent.height / 2
                                    spacing: Variables.visualizerGap

                                    Repeater {
                                        model: visualizerProgressContainer.barCount
                                        Rectangle {
                                            width: (parent.width - (parent.spacing * (visualizerProgressContainer.barCount - 1))) / visualizerProgressContainer.barCount
                                            height: Math.min(parent.height, Math.max(visualizerProgressContainer.minBarHeight, (visualizerProgressContainer.audioData[index] || 0) * parent.height * visualizerProgressContainer.barScale))
                                            color: Variables.uiColor
                                            radius: Variables.barRadius
                                            anchors.bottom: parent.bottom
                                            
                                            Behavior on height {
                                                NumberAnimation { 
                                                    duration: (mpris.activePlayer && mpris.activePlayer.isPlaying) ? 0 : Variables.animationDurationUI
                                                    easing.type: Easing.InOutCubic
                                                }
                                            }
                                        }
                                    }
                                }

                                Row {
                                    width: parent.width
                                    height: parent.height / 2
                                    spacing: Variables.visualizerGap

                                    Repeater {
                                        model: visualizerProgressContainer.barCount
                                        Rectangle {
                                            width: (parent.width - (parent.spacing * (visualizerProgressContainer.barCount - 1))) / visualizerProgressContainer.barCount
                                            height: Math.min(parent.height, Math.max(visualizerProgressContainer.minBarHeight, (visualizerProgressContainer.audioData[index] || 0) * parent.height * visualizerProgressContainer.barScale))
                                            color: Variables.uiColor
                                            radius: Variables.barRadius
                                            anchors.top: parent.top
                                            
                                            Behavior on height {
                                                NumberAnimation { 
                                                    duration: (mpris.activePlayer && mpris.activePlayer.isPlaying) ? 0 : Variables.animationDurationUI
                                                    easing.type: Easing.InOutCubic
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Item {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                
                                width: {
                                    const length = mpris.activePlayer ? Number(mpris.activePlayer.length || 0) : 0
                                    if (length > 0) {
                                        return parent.width * Math.min(1, Math.max(0, mpris.displayPosition / length))
                                    }
                                    return 0
                                }

                                clip: true

                                Behavior on width {
                                    NumberAnimation {
                                        duration: (mpris.progressSnap || mpris.seeking) ? 0
                                            : (mpris.playerIsPlaying ? 250 : Variables.fadeAnimation)
                                        easing.type: Easing.Linear
                                    }
                                }

                                Column {
                                    width: visualizerProgressContainer.width
                                    height: visualizerProgressContainer.height
                                    spacing: -visualizerProgressContainer.minBarHeight / 1.5

                                    Row {
                                        width: parent.width
                                        height: parent.height / 2
                                        spacing: Variables.visualizerGap

                                        Repeater {
                                            model: visualizerProgressContainer.barCount
                                            Rectangle {
                                                width: (parent.width - (parent.spacing * (visualizerProgressContainer.barCount - 1))) / visualizerProgressContainer.barCount
                                                height: Math.min(parent.height, Math.max(visualizerProgressContainer.minBarHeight, (visualizerProgressContainer.audioData[index] || 0) * parent.height * visualizerProgressContainer.barScale))
                                                color: Variables.iconColor
                                                radius: Variables.barRadius
                                                anchors.bottom: parent.bottom
                                                
                                                Behavior on height {
                                                    NumberAnimation { 
                                                        duration: (mpris.activePlayer && mpris.activePlayer.isPlaying) ? 0 : Variables.animationDurationUI
                                                        easing.type: Easing.InOutCubic
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Row {
                                        width: parent.width
                                        height: parent.height / 2
                                        spacing: Variables.visualizerGap

                                        Repeater {
                                            model: visualizerProgressContainer.barCount
                                            Rectangle {
                                                width: (parent.width - (parent.spacing * (visualizerProgressContainer.barCount - 1))) / visualizerProgressContainer.barCount
                                                height: Math.min(parent.height, Math.max(visualizerProgressContainer.minBarHeight, (visualizerProgressContainer.audioData[index] || 0) * parent.height * visualizerProgressContainer.barScale))
                                                color: Variables.buttonColor
                                                radius: Variables.barRadius
                                                anchors.top: parent.top

                                                Behavior on height {
                                                    NumberAnimation {
                                                        duration: (mpris.activePlayer && mpris.activePlayer.isPlaying) ? 0 : Variables.animationDurationUI
                                                        easing.type: Easing.InOutCubic
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                visible: Variables.mediaShowTime
                                text: mpris.activePlayer ? mpris.formatTime(mpris.activePlayer.length) : "0:00"
                                color: Variables.uiColor
                                opacity: 0.7
                                font.pixelSize: Variables.fontSize * 0.7
                                font.weight: Font.Medium
                            }
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: Variables.spacing * 0.75
                            spacing: Variables.spacing * 2.3

                            Rectangle {
                                id: shuffleButton

                                readonly property bool available: Boolean(mpris.activePlayer && mpris.activePlayer.shuffleSupported)
                                readonly property bool isActive: available && Boolean(mpris.activePlayer.shuffle)

                                Layout.preferredWidth: Variables.circleWidth * 1.35
                                Layout.preferredHeight: Variables.circleHeight * 1.35
                                radius: Variables.circleRadius
                                color: Variables.buttonColor
                                opacity: available ? 1.0 : 0.3
                                transformOrigin: Item.Center

                                onIsActiveChanged: shuffleToggleAnim.restart()

                                scale: shuffleMouse.pressed ? 0.86 : 1.0
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: shuffleMouse.pressed ? 90 : 280
                                        easing.type: shuffleMouse.pressed ? Easing.OutCubic : Easing.OutBack
                                        easing.overshoot: 1.6
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Variables.textColor
                                    opacity: shuffleMouse.pressed ? 0.14 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: Variables.fadeAnimation } }
                                }

                                Text {
                                    id: shuffleIcon
                                    anchors.centerIn: parent
                                    text: "\uF074"
                                    color: shuffleButton.isActive ? Variables.iconColor : Variables.textColor
                                    opacity: shuffleButton.isActive ? 1.0 : 0.7
                                    font.pixelSize: Variables.fontSize
                                    transformOrigin: Item.Center

                                    SequentialAnimation {
                                        id: shuffleToggleAnim

                                        ParallelAnimation {
                                            NumberAnimation {
                                                target: shuffleIcon
                                                property: "rotation"
                                                to: -14
                                                duration: 110
                                                easing.type: Easing.OutQuad
                                            }
                                            NumberAnimation {
                                                target: shuffleIcon
                                                property: "scale"
                                                to: 1.2
                                                duration: 110
                                                easing.type: Easing.OutQuad
                                            }
                                        }

                                        ParallelAnimation {
                                            NumberAnimation {
                                                target: shuffleIcon
                                                property: "rotation"
                                                to: 10
                                                duration: 160
                                                easing.type: Easing.InOutQuad
                                            }
                                            NumberAnimation {
                                                target: shuffleIcon
                                                property: "scale"
                                                to: 1.0
                                                duration: 200
                                                easing.type: Easing.OutBack
                                                easing.overshoot: 1.6
                                            }
                                        }

                                        NumberAnimation {
                                            target: shuffleIcon
                                            property: "rotation"
                                            to: 0
                                            duration: 150
                                            easing.type: Easing.OutBack
                                            easing.overshoot: 1.4
                                        }
                                    }

                                    Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
                                    Behavior on opacity { NumberAnimation { duration: Variables.fadeAnimation } }
                                }

                                MouseArea {
                                    id: shuffleMouse
                                    anchors.fill: parent
                                    enabled: shuffleButton.available
                                    cursorShape: shuffleButton.available ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        if (mpris.activePlayer) mpris.activePlayer.shuffle = !mpris.activePlayer.shuffle
                                    }
                                }
                            }

                            Rectangle {
                                id: prevButton
                                Layout.preferredWidth: Variables.circleWidth * 1.35
                                Layout.preferredHeight: Variables.circleHeight * 1.35
                                radius: Variables.circleRadius
                                color: Variables.buttonColor
                                transformOrigin: Item.Center

                                scale: prevMouse.pressed ? 0.86 : 1.0
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: prevMouse.pressed ? 90 : 280
                                        easing.type: prevMouse.pressed ? Easing.OutCubic : Easing.OutBack
                                        easing.overshoot: 1.6
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Variables.textColor
                                    opacity: prevMouse.pressed ? 0.14 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: Variables.fadeAnimation } }
                                }

                                Text {
                                    id: prevIcon
                                    anchors.centerIn: parent
                                    anchors.horizontalCenterOffset: 0
                                    text: ""
                                    color: Variables.textColor
                                    font.pixelSize: Variables.fontSize * 1.15
                                    transformOrigin: Item.Center

                                    SequentialAnimation {
                                        id: prevBounceAnim
                                        ParallelAnimation {
                                            NumberAnimation {
                                                target: prevIcon
                                                property: "anchors.horizontalCenterOffset"
                                                to: -8
                                                duration: 90
                                                easing.type: Easing.OutQuad
                                            }
                                            NumberAnimation {
                                                target: prevIcon
                                                property: "scale"
                                                to: 1.15
                                                duration: 90
                                                easing.type: Easing.OutQuad
                                            }
                                        }
                                        ParallelAnimation {
                                            NumberAnimation {
                                                target: prevIcon
                                                property: "anchors.horizontalCenterOffset"
                                                to: 0
                                                duration: 260
                                                easing.type: Easing.OutBack
                                                easing.overshoot: 1.8
                                            }
                                            NumberAnimation {
                                                target: prevIcon
                                                property: "scale"
                                                to: 1.0
                                                duration: 260
                                                easing.type: Easing.OutBack
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: prevMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        prevBounceAnim.restart()
                                        if (mpris.activePlayer) mpris.activePlayer.previous()
                                    }
                                }
                            }

                            Rectangle {
                                id: playPauseButton
                                readonly property bool isPlaying: Boolean(mpris.activePlayer && mpris.activePlayer.isPlaying)

                                Layout.preferredWidth: Variables.circleWidth * 2.7
                                Layout.preferredHeight: Variables.circleHeight * 1.35
                                radius: Variables.circleRadius
                                color: Variables.borderColor
                                transformOrigin: Item.Center

                                scale: playMouse.pressed ? 0.86 : 1.0
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: playMouse.pressed ? 90 : 300
                                        easing.type: playMouse.pressed ? Easing.OutCubic : Easing.OutBack
                                        easing.overshoot: 1.7
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Variables.textColor
                                    opacity: playMouse.pressed ? 0.14 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 140 } }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    color: Variables.textColor
                                    font.pixelSize: Variables.fontSize * 1.15
                                    transformOrigin: Item.Center

                                    opacity: playPauseButton.isPlaying ? 1.0 : 0.0
                                    scale: playPauseButton.isPlaying ? 1.0 : 0.45

                                    Behavior on opacity {
                                        NumberAnimation { duration: 180; easing.type: Easing.InOutCubic }
                                    }
                                    Behavior on scale {
                                        NumberAnimation {
                                            duration: 280
                                            easing.type: playPauseButton.isPlaying ? Easing.OutBack : Easing.InCubic
                                            easing.overshoot: 1.5
                                        }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    color: Variables.textColor
                                    font.pixelSize: Variables.fontSize
                                    transformOrigin: Item.Center

                                    opacity: playPauseButton.isPlaying ? 0.0 : 1.0
                                    scale: playPauseButton.isPlaying ? 0.45 : 1.0

                                    Behavior on opacity {
                                        NumberAnimation { duration: 180; easing.type: Easing.InOutCubic }
                                    }
                                    Behavior on scale {
                                        NumberAnimation {
                                            duration: 280
                                            easing.type: !playPauseButton.isPlaying ? Easing.OutBack : Easing.InCubic
                                            easing.overshoot: 1.5
                                        }
                                    }
                                }

                                MouseArea {
                                    id: playMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mpris.activePlayer && mpris.activePlayer.togglePlaying()
                                }
                            }

                            Rectangle {
                                id: nextButton
                                Layout.preferredWidth: Variables.circleWidth * 1.35
                                Layout.preferredHeight: Variables.circleHeight * 1.35
                                radius: Variables.circleRadius
                                color: Variables.buttonColor
                                transformOrigin: Item.Center

                                scale: nextMouse.pressed ? 0.86 : 1.0
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: nextMouse.pressed ? 90 : 280
                                        easing.type: nextMouse.pressed ? Easing.OutCubic : Easing.OutBack
                                        easing.overshoot: 1.6
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Variables.textColor
                                    opacity: nextMouse.pressed ? 0.14 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 140 } }
                                }

                                Text {
                                    id: nextIcon
                                    anchors.centerIn: parent
                                    anchors.horizontalCenterOffset: 0
                                    text: ""
                                    color: Variables.textColor
                                    font.pixelSize: Variables.fontSize * 1.15
                                    transformOrigin: Item.Center

                                    SequentialAnimation {
                                        id: nextBounceAnim
                                        ParallelAnimation {
                                            NumberAnimation {
                                                target: nextIcon
                                                property: "anchors.horizontalCenterOffset"
                                                to: 8
                                                duration: 90
                                                easing.type: Easing.OutQuad
                                            }
                                            NumberAnimation {
                                                target: nextIcon
                                                property: "scale"
                                                to: 1.15
                                                duration: 90
                                                easing.type: Easing.OutQuad
                                            }
                                        }
                                        ParallelAnimation {
                                            NumberAnimation {
                                                target: nextIcon
                                                property: "anchors.horizontalCenterOffset"
                                                to: 0
                                                duration: 260
                                                easing.type: Easing.OutBack
                                                easing.overshoot: 1.8
                                            }
                                            NumberAnimation {
                                                target: nextIcon
                                                property: "scale"
                                                to: 1.0
                                                duration: 260
                                                easing.type: Easing.OutBack
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: nextMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        nextBounceAnim.restart()
                                        if (mpris.activePlayer) mpris.activePlayer.next()
                                    }
                                }
                            }

                            Rectangle {
                                id: loopButton

                                readonly property bool available: Boolean(mpris.activePlayer && mpris.activePlayer.loopSupported)
                                readonly property int loopState: {
                                    const player = mpris.activePlayer
                                    if (!available || !player) return 0
                                    if (player.loopState === MprisLoopState.Playlist) return 1
                                    if (player.loopState === MprisLoopState.Track) return 2
                                    return 0
                                }
                                readonly property bool isActive: loopState !== 0

                                Layout.preferredWidth: Variables.circleWidth * 1.35
                                Layout.preferredHeight: Variables.circleHeight * 1.35
                                radius: Variables.circleRadius
                                color: Variables.buttonColor
                                opacity: available ? 1.0 : 0.3
                                transformOrigin: Item.Center

                                onLoopStateChanged: loopCycleAnim.restart()

                                scale: loopMouse.pressed ? 0.86 : 1.0
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: loopMouse.pressed ? 90 : 280
                                        easing.type: loopMouse.pressed ? Easing.OutCubic : Easing.OutBack
                                        easing.overshoot: 1.6
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Variables.textColor
                                    opacity: loopMouse.pressed ? 0.14 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: Variables.fadeAnimation } }
                                }

                                Text {
                                    id: loopIcon
                                    anchors.centerIn: parent
                                    text: loopButton.loopState === 2 ? "󰑘"
                                        : loopButton.loopState === 1 ? "󰑖" : "󰑗"
                                    color: loopButton.isActive ? Variables.iconColor : Variables.textColor
                                    opacity: loopButton.isActive ? 1.0 : 0.7
                                    font.pixelSize: Variables.fontSize
                                    transformOrigin: Item.Center

                                    SequentialAnimation {
                                        id: loopCycleAnim

                                        ParallelAnimation {
                                            NumberAnimation {
                                                target: loopIcon
                                                property: "rotation"
                                                to: 360
                                                duration: 420
                                                easing.type: Easing.InOutCubic
                                            }
                                            NumberAnimation {
                                                target: loopIcon
                                                property: "scale"
                                                to: 1.18
                                                duration: 150
                                                easing.type: Easing.OutQuad
                                            }
                                        }

                                        NumberAnimation {
                                            target: loopIcon
                                            property: "scale"
                                            to: 1.0
                                            duration: 200
                                            easing.type: Easing.OutBack
                                            easing.overshoot: 1.5
                                        }

                                        ScriptAction {
                                            script: loopIcon.rotation = 0
                                        }
                                    }

                                    Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
                                    Behavior on opacity { NumberAnimation { duration: Variables.fadeAnimation } }
                                }

                                MouseArea {
                                    id: loopMouse
                                    anchors.fill: parent
                                    enabled: loopButton.available
                                    cursorShape: loopButton.available ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: mpris.cycleLoopStatus()
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        id: lyricsColumn

                        visible: mpris.lyricsVisible
                        opacity: mpris.lyricsVisible ? 1.0 : 0.0
                        Layout.preferredWidth: mpris.lyricsVisible ? expandedContainer.lyricsWidth : 0
                        Layout.minimumWidth: Layout.preferredWidth
                        Layout.maximumWidth: Layout.preferredWidth
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Variables.spacing

                        Behavior on Layout.preferredWidth {
                            NumberAnimation {
                                duration: Variables.fadeAnimation
                                easing.type: Easing.InOutCubic
                            }
                        }
                        Behavior on opacity {
                            NumberAnimation { duration: Variables.fadeAnimation }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 0
                            clip: true

                            Text {
                                anchors.fill: parent
                                visible: mpris.lyricLines.length === 0 || !mpris.lyricsSynced
                                text: mpris.lyricsStatus
                                font.pixelSize: Variables.fontSize
                                color: Variables.textColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                wrapMode: Text.Wrap
                            }

                            Row {
                                id: ohFacePlaceholder

                                readonly property bool shouldShow: mpris.lyricsSynced
                                    && mpris.lyricLines.length > 0
                                    && lyricsListView.currentLineText === ""

                                anchors.centerIn: parent
                                spacing: Variables.fontSize * 0.45
                                transformOrigin: Item.Center

                                opacity: shouldShow ? 1.0 : 0.0
                                scale: shouldShow ? 1.0 : 0.85
                                visible: opacity > 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Variables.fadeAnimation * 0.5
                                        easing.type: Easing.InOutCubic
                                    }
                                }
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Variables.fadeAnimation * 0.5
                                        easing.type: Easing.InOutCubic
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -Variables.fontSize * 0.69 //heh nice
                                    text: "("
                                    color: Variables.uiColor
                                    font.pixelSize: Variables.fontSize * 2.2
                                    opacity: 0.85
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -Variables.fontSize * 0.69 //heh nice
                                    text: ""
                                    color: Variables.uiColor
                                    font.pixelSize: Variables.fontSize * 0.9
                                    opacity: 0.85
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: Variables.fontSize * 0.18
                                    text: ""
                                    color: Variables.uiColor
                                    font.pixelSize: Variables.fontSize * 1.15
                                    transformOrigin: Item.Center

                                    SequentialAnimation on scale {
                                        running: ohFacePlaceholder.visible && Variables.expandedState
                                        loops: Animation.Infinite

                                        NumberAnimation {
                                            to: 1.18
                                            duration: 900
                                            easing.type: Easing.InOutSine
                                        }
                                        NumberAnimation {
                                            to: 0.95
                                            duration: 900
                                            easing.type: Easing.InOutSine
                                        }
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -Variables.fontSize * 0.69 //heh nice
                                    text: ""
                                    color: Variables.uiColor
                                    font.pixelSize: Variables.fontSize * 0.9
                                    opacity: 0.85
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -Variables.fontSize * 0.69 //heh nice
                                    text: ")"
                                    color: Variables.uiColor
                                    font.pixelSize: Variables.fontSize * 2.2
                                    opacity: 0.85
                                }
                            }

                            ListView {
                                id: lyricsListView

                                anchors.fill: parent
                                visible: mpris.lyricsSynced && mpris.lyricLines.length > 0
                                clip: true
                                model: mpris.lyricsSynced ? mpris.lyricLines.length : 0
                                interactive: true
                                // One lyric part fills the whole column at a time;
                                // scrolling snaps part by part.
                                highlightRangeMode: ListView.StrictlyEnforceRange
                                preferredHighlightBegin: 0
                                preferredHighlightEnd: height
                                snapMode: ListView.SnapOneItem
                                highlightMoveDuration: Variables.fadeAnimation
                                highlightMoveVelocity: -1

                                // Follow the player, but never fight the user
                                // while they are flicking through lines.
                                Connections {
                                    target: mpris
                                    function onCurrentLyricIndexChanged() {
                                        if (mpris.currentLyricIndex >= 0 && !lyricsListView.moving)
                                            lyricsListView.currentIndex = mpris.currentLyricIndex
                                    }
                                }
                                onVisibleChanged: {
                                    if (visible && mpris.currentLyricIndex >= 0)
                                        currentIndex = mpris.currentLyricIndex
                                }
                                Component.onCompleted: {
                                    if (mpris.currentLyricIndex >= 0)
                                        currentIndex = mpris.currentLyricIndex
                                }

                                delegate: Item {
                                    id: lyricLine

                                    required property int index
                                    readonly property bool isCurrent: index === mpris.currentLyricIndex

                                    width: lyricsListView.width
                                    height: lyricsListView.height

                                    Text {
                                        anchors.fill: parent
                                        text: mpris.lyricLines[index] ? mpris.lyricLines[index].text : ""
                                        color: Variables.uiColor
                                        font.pixelSize: Variables.fontSize
                                        font.bold: true
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        wrapMode: Text.Wrap
                                        elide: Text.ElideRight
                                        opacity: lyricLine.isCurrent ? 1.0 : 0.35

                                        Behavior on opacity {
                                            NumberAnimation { duration: Variables.fadeAnimation; easing.type: Easing.InOutCubic }
                                        }
                                    }

                                    TapHandler {
                                        onTapped: mpris.seekToTime(mpris.lyricLines[index].time)
                                    }

                                    HoverHandler {
                                        cursorShape: Qt.PointingHandCursor
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}