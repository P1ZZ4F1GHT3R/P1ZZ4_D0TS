import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../"

ColumnLayout {
    id: root
    spacing: Variables.settingsControlGap

    property bool activating: false
    property bool confirmDeactivation: false
    property bool licenseError: false
    property string licenseKey: ""
    property int activationStep: 0
    property var activationLogs: []
    property int activationMs: 0
    property int entropyBits: 4096
    readonly property int activationLogLimit: 40

    // "ok": activated, "busy": activation running, "warn": unactivated
    readonly property string statusPhase: activating ? "busy"
        : !Variables.activateLinux ? "ok" : "warn"
    readonly property real progressValue: activating
        ? (activationStep + 1) / activationSteps.length
        : !Variables.activateLinux ? 1 : 0

    readonly property var activationSteps: [
        "Validating cryptographic licence key…",
        "Negotiating connection with attestation servers…",
        "Verifying hardware root-of-trust and TPM state…",
        "Applying updated DRM display policies…"
    ]

    readonly property var telemetryModel: [
        { label: "CIPHER", value: root.activating ? "TLS_AES_256_GCM" : "—" },
        { label: "ENTROPY", value: root.activating ? root.entropyBits + " bit" : "—" },
        { label: "PCR[7]", value: root.activating ? "SEALED" : "—" },
        { label: "NONCE", value: root.activating ? "ECDH P-256" : "—" }
    ]

    function randomActivationDelay() {
        return 1800 + Math.floor(Math.random() * 2401)
    }

    function randomLogDelay() {
        return 180 + Math.floor(Math.random() * 321)
    }

    function getSyslogTimestamp() {
        const d = new Date()
        const m = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        const pad = (n) => ("0" + n).slice(-2)
        return m[d.getMonth()] + " " + pad(d.getDate()) + " " + pad(d.getHours()) + ":" + pad(d.getMinutes()) + ":" + pad(d.getSeconds())
    }

    function randomActivationLog() {
        const messages = [
            "actd[412]: Validating hardware UUID against DMI tables...",
            "actd[412]: TPM 2.0 PCR7 state matches expected Secure Boot policy",
            "kernel: tpm_crb MSFT0101:00: [Firmware Bug]: ACPI region does not cover the entire buffer",
            "actd[412]: Initiating TLS 1.3 handshake with attestation.kernel.org:443",
            "actd[412]: Handshake complete. Cipher: TLS_AES_256_GCM_SHA384",
            "actd[412]: Transmitting cryptographic attestation payload (2048 bytes)...",
            "kernel: [drm] Updating display DRM policy (0x0 -> 0x1)",
            "actd[412]: Server challenge received, computing ECDH response...",
            "actd[412]: Signature verified against trusted Root CA",
            "actd[412]: Provisioning offline activation token to /sys/firmware/efi/efivars/",
            "dbus-daemon[390]: [system] Activating service name='org.freedesktop.LicenseManager'",
            "dbus-daemon[390]: [system] Successfully activated service 'org.freedesktop.LicenseManager'",
            "systemd[1]: Reloading system manager configuration...",
            "audit[412]: USER_AUTH pid=412 uid=0 auid=4294967295 ses=4294967295 msg='op=license_verify'",
            "actd[412]: Hardware fingerprint match: 99.4% (acceptable threshold >= 95%)",
            "actd[412]: Measuring entropy pool: " + root.entropyBits + " bits available",
            "actd[412]: Re-sealing LUKS header against TPM PCR[7]...",
            "kernel: tpm tpm0: extending PCR bank SHA-256, digest verified",
            "actd[412]: Nonce exchange complete, session key derived",
            "actd[412]: DRM watermark bitmap invalidated at 0x7ffd3a2c",
            "systemd[1]: linux-activation.service: Main process exited, code=exited, status=0/SUCCESS",
            "actd[412]: Attestation log rotated, 1 previous session archived"
        ]
        return getSyslogTimestamp() + " localhost " + messages[Math.floor(Math.random() * messages.length)]
    }

    function addActivationLog(message) {
        const entries = activationLogs.slice()
        entries.push(message)
        activationLogs = entries.slice(-activationLogLimit)
        Qt.callLater(() => activationLogView.positionViewAtEnd())
    }

    function formatUptime() {
        const s = Math.floor(activationMs / 1000)
        return ("0" + Math.floor(s / 60)).slice(-2) + ":" + ("0" + (s % 60)).slice(-2)
    }

    function hasValidLicenceKey() {
        return /^[A-Za-z0-9]{5}(-[A-Za-z0-9]{5}){4}$/.test(licenseKey.trim())
    }

    function formatLicenceKey(value) {
        const compact = String(value).replace(/[^A-Za-z0-9]/g, "").slice(0, 25)
        return compact.replace(/(.{5})(?=.)/g, "$1-")
    }

    function beginActivation() {
        if (!hasValidLicenceKey()) {
            licenseError = true
            return
        }

        licenseError = false
        confirmDeactivation = false
        activating = true
        activationStep = 0
        activationMs = 0
        activationLogs = []
        addActivationLog(getSyslogTimestamp() + " localhost systemd[1]: Starting Linux Hardware Attestation Daemon...")
        activationTimer.interval = randomActivationDelay()
        activationTimer.start()
        activationLogTimer.interval = randomLogDelay()
        activationLogTimer.start()
    }

    function deactivate() {
        activationTimer.stop()
        activating = false
        activationStep = 0
        confirmDeactivation = false
        activationLogTimer.stop()
        activationLogs = [getSyslogTimestamp() + " localhost systemd[1]: linux-activation.service: Deactivated successfully."]
        Variables.activateLinux = true
    }

    Timer {
        id: activationTimer
        interval: 800
        repeat: true
        onTriggered: {
            activationStep += 1
            if (activationStep >= activationSteps.length) {
                stop()
                activationLogTimer.stop()
                activating = false
                root.addActivationLog(root.getSyslogTimestamp() + " localhost actd[412]: Activation successful. DRM watermark revoked.")
                Variables.activateLinux = false
                root.licenseKey = ""
                licenceField.clear()
            } else {
                root.addActivationLog(root.randomActivationLog())
                interval = root.randomActivationDelay()
            }
        }
    }

    Timer {
        id: activationLogTimer
        interval: 300
        repeat: true
        onTriggered: {
            root.addActivationLog(root.randomActivationLog())
            interval = root.randomLogDelay()
        }
    }

    Timer {
        id: uptimeTimer
        interval: 100
        repeat: true
        running: root.activating
        onTriggered: root.activationMs += 100
    }

    Timer {
        id: telemetryTimer
        interval: 250
        repeat: true
        running: root.activating
        onTriggered: root.entropyBits = 3700 + Math.floor(Math.random() * 500)
    }

    // Terminal on top, filling all the height the controls below don't need.
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: Variables.settingsFieldHeight * 3
        color: Variables.uiColor
        radius: Variables.settingsInputRadius
        border.color: root.activating ? Variables.buttonColor : Qt.alpha(Variables.iconColor, 0.35)
        border.width: Variables.borderWidth
        clip: true

        Behavior on border.color { ColorAnimation { duration: 140 } }

        ListView {
            id: activationLogView
            anchors.fill: parent
            anchors.margins: Variables.settingsControlTextSpacing + 1
            clip: true
            spacing: 2
            model: root.activationLogs

            header: Rectangle {
                width: activationLogView.width
                height: Variables.settingsFieldHeight * 0.6
                readonly property real headerRadius: Math.max(0, Variables.settingsInputRadius - activationLogView.anchors.margins)
                topLeftRadius: headerRadius
                topRightRadius: headerRadius
                color: root.activating ? Variables.buttonColor : Qt.alpha(Variables.iconColor, 0.14)

                Behavior on color { ColorAnimation { duration: 140 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Variables.settingsControlGap
                    anchors.rightMargin: Variables.settingsControlGap
                    spacing: Variables.settingsControlGap

                    Text {
                        Layout.fillWidth: true
                        text: root.activating ? "● linux-activation.service - Activating" : "○ linux-activation.service - Inactive"

                        color: root.activating ? Variables.uiColor : Variables.textColor
                        font.family: "monospace"
                        font.pixelSize: Variables.fontSize * 0.58
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.1
                        elide: Text.ElideRight

                        SequentialAnimation on opacity {
                            running: root.activating
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.55; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                        }
                    }

                    Text {
                        text: root.activating ? root.formatUptime()
                            : activationLogView.count > 0 ? activationLogView.count + " entries" : ""
                        color: root.activating ? Variables.uiColor : Variables.textColor
                        opacity: root.activating ? 0.9 : 0.5
                        font.family: "monospace"
                        font.pixelSize: Variables.fontSize * 0.56
                    }
                }
            }

            delegate: RowLayout {
                required property var modelData
                width: ListView.view.width
                spacing: Variables.settingsControlGap

                readonly property int sep: modelData.indexOf(" localhost ")
                readonly property string ts: sep >= 0 ? modelData.substring(0, sep) : ""
                readonly property string msg: sep >= 0 ? modelData.substring(sep + 11) : modelData
                readonly property bool isDaemon: msg.indexOf("actd[") === 0
                readonly property bool isKernel: msg.indexOf("kernel:") === 0 || msg.indexOf("Firmware Bug") >= 0 || msg.indexOf("audit[") === 0

                Text {
                    visible: parent.ts !== ""
                    text: parent.ts
                    color: Variables.textColor
                    opacity: 0.42
                    font.family: "monospace"
                    font.pixelSize: Variables.fontSize * 0.58
                }

                Text {
                    Layout.fillWidth: true
                    text: parent.msg
                    color: parent.isDaemon ? Variables.iconColor
                        : parent.isKernel ? Variables.buttonColor
                        : Variables.textColor
                    opacity: parent.isDaemon || parent.isKernel ? 0.95 : 0.78
                    font.family: "monospace"
                    font.pixelSize: Variables.fontSize * 0.58
                    elide: Text.ElideRight
                }
            }

            footer: Text {
                width: activationLogView.width
                visible: activationLogView.count > 0
                text: "▌"
                color: Variables.iconColor
                font.family: "monospace"
                font.pixelSize: Variables.fontSize * 0.58
                opacity: root.activating ? 1.0 : 0.5

                SequentialAnimation on opacity {
                    running: root.activating
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.15; duration: 450 }
                    NumberAnimation { to: 1.0; duration: 450 }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: activationLogView.count === 0 && !root.activating
                text: "actd — Linux Hardware Attestation Daemon\nv2.4.1 · attestation.kernel.org:443\n\nNo journal entries yet.\nBegin activation to watch the daemon at work."
                color: Variables.textColor
                opacity: 0.7
                font.family: "monospace"
                font.pixelSize: Variables.fontSize * 0.58
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    // Status hero: badge, title and subtitle.
    Item {
        id: badgeContainer
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: Variables.scaled(136)
        Layout.preferredHeight: Variables.scaled(136)

        Rectangle {
            id: ring1
            anchors.centerIn: parent
            width: statusBadge.width
            height: width
            radius: width / 2
            color: "transparent"
            border.color: Variables.buttonColor
            border.width: 1
            visible: root.statusPhase === "busy"
            opacity: 0

            SequentialAnimation on scale {
                running: root.statusPhase === "busy"
                loops: Animation.Infinite
                NumberAnimation { from: 1.0; to: 1.6; duration: 1400; easing.type: Easing.OutCubic }
            }
            SequentialAnimation on opacity {
                running: root.statusPhase === "busy"
                loops: Animation.Infinite
                NumberAnimation { from: 0.5; to: 0.0; duration: 1400 }
            }
        }

        Rectangle {
            id: ring2
            anchors.centerIn: parent
            width: statusBadge.width
            height: width
            radius: width / 2
            color: "transparent"
            border.color: Variables.buttonColor
            border.width: 1
            visible: root.statusPhase === "busy"
            opacity: 0

            SequentialAnimation on scale {
                running: root.statusPhase === "busy"
                loops: Animation.Infinite
                PauseAnimation { duration: 700 }
                NumberAnimation { from: 1.0; to: 1.6; duration: 1400; easing.type: Easing.OutCubic }
            }
            SequentialAnimation on opacity {
                running: root.statusPhase === "busy"
                loops: Animation.Infinite
                PauseAnimation { duration: 700 }
                NumberAnimation { from: 0.5; to: 0.0; duration: 1400 }
            }
        }

        Rectangle {
            id: statusBadge
            anchors.centerIn: parent
            width: Variables.scaled(84)
            height: Variables.scaled(84)
            radius: width / 2
            color: root.statusPhase === "warn"
                ? Qt.alpha(Variables.buttonColor, 0.24)
                : Qt.alpha(Variables.iconColor, 0.24)
            scale: root.activating ? 1.0 : (badgeMouse.containsMouse ? 1.06 : 1.0)

            Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
            Behavior on scale {
                NumberAnimation {
                    duration: badgeMouse.containsMouse ? 90 : 220
                    easing.type: badgeMouse.containsMouse ? Easing.OutCubic : Easing.OutBack
                    easing.overshoot: 1.6
                }
            }

            property real spinAngle: 0
            RotationAnimation on spinAngle {
                running: root.statusPhase === "busy"
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 1600
            }

            Text {
                anchors.centerIn: parent
                text: root.statusPhase === "ok" ? "󰄬" : root.statusPhase === "busy" ? "󰑓" : "󰀪"
                font.pixelSize: Variables.fontSize * 2.0
                color: root.statusPhase === "warn" ? Variables.buttonColor : Variables.iconColor
                rotation: root.statusPhase === "busy" ? statusBadge.spinAngle : 0

                Behavior on rotation {
                    enabled: root.statusPhase !== "busy"
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }
                Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
            }

            MouseArea {
                id: badgeMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }

            SettingsToolTip {
                visible: badgeMouse.containsMouse
                text: root.statusPhase === "ok" ? "Your copy of Linux is genuine."
                    : root.statusPhase === "busy" ? "Attestation in progress, hang tight."
                    : "This copy of Linux is not activated."
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: !Variables.activateLinux ? "Linux is activated" : "Activate Linux"
        font.pixelSize: Variables.fontSize * 1.25
        font.weight: Font.DemiBold
        color: Variables.textColor
        horizontalAlignment: Text.AlignHCenter
    }

    Text {
        Layout.fillWidth: true
        Layout.preferredWidth: Variables.scaled(320)
        text: activating ? activationSteps[Math.min(activationStep, activationSteps.length - 1)]
            : confirmDeactivation
                ? "Warning: this will restore the Activate Linux watermark."
                : !Variables.activateLinux
                ? "Your copy of Linux is genuine."
                : "Activate Linux to remove this completely necessary warning."
        font.pixelSize: Variables.fontSize * 0.7
        color: confirmDeactivation && !activating ? Variables.buttonColor : Variables.textColor
        opacity: 0.85
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap

        Behavior on color { ColorAnimation { duration: 140 } }
    }

    // Live telemetry readouts; dimmed to "—" when the daemon is idle.
    RowLayout {
        Layout.fillWidth: true
        spacing: Variables.settingsControlGap
        opacity: root.activating ? 1.0 : 0.6

        Behavior on opacity { NumberAnimation { duration: 200 } }

        Repeater {
            model: root.telemetryModel

            delegate: Rectangle {
                id: telemetryTile
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: Variables.scaled(60)
                radius: Variables.settingsInputRadius
                color: Variables.uiColor
                border.color: root.activating ? Qt.alpha(Variables.iconColor, 0.45) : Variables.borderColor
                border.width: Variables.borderWidth

                Behavior on border.color { ColorAnimation { duration: 200 } }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 3

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: telemetryTile.modelData.label
                        color: Variables.textColor
                        opacity: 0.55
                        font.pixelSize: Variables.fontSize * 0.52
                        font.letterSpacing: 1.4
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: telemetryTile.modelData.value
                        color: root.activating ? Variables.iconColor : Variables.textColor
                        opacity: root.activating ? 1.0 : 0.5
                        font.family: "monospace"
                        font.pixelSize: Variables.fontSize * 0.62
                        elide: Text.ElideRight

                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                }
            }
        }
    }

    TextField {
        id: licenceField
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: Variables.settingsFieldHeight
        visible: Variables.activateLinux && !root.activating && !root.confirmDeactivation
        text: root.licenseKey
        placeholderText: "XXXXX-XXXXX-XXXXX-XXXXX-XXXXX"
        placeholderTextColor: Qt.alpha(Variables.textColor, 0.4)
        selectByMouse: true
        color: Variables.textColor
        font.pixelSize: Variables.fontSize * 0.72
        font.letterSpacing: 1.2 * Variables.uiScale
        horizontalAlignment: TextInput.AlignHCenter
        leftPadding: Variables.settingsFieldHorizontalPadding
        rightPadding: Variables.settingsFieldHorizontalPadding
        onTextEdited: {
            const formatted = root.formatLicenceKey(text)
            if (text !== formatted) {
                text = formatted
                cursorPosition = text.length
            }
            root.licenseKey = formatted
            root.licenseError = false
        }
        onAccepted: root.beginActivation()

        background: Rectangle {
            color: Variables.uiColor
            radius: Variables.settingsInputRadius
            border.color: root.licenseError ? Variables.buttonColor
                : licenceField.activeFocus ? Variables.iconColor : Variables.borderColor
            border.width: Variables.borderWidth

            Behavior on border.color { ColorAnimation { duration: 140 } }
        }

        SettingsToolTip {
            visible: licenceField.hovered && !licenceField.activeFocus
            text: "Enter a completely legitimate five-part licence key to activate Linux."
        }
    }

    // Live banner replaces the licence field while the service runs.
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Variables.settingsFieldHeight
        visible: root.activating || root.confirmDeactivation
        radius: Variables.settingsInputRadius
        color: Variables.uiColor
        border.color: root.confirmDeactivation && !root.activating ? Variables.buttonColor : Qt.alpha(Variables.iconColor, 0.45)
        border.width: Variables.borderWidth

        Behavior on border.color { ColorAnimation { duration: 200 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Variables.settingsFieldHorizontalPadding
            anchors.rightMargin: Variables.settingsFieldHorizontalPadding
            spacing: Variables.settingsControlGap

            Text {
                text: root.confirmDeactivation && !root.activating ? "󰀪" : "󰑓"
                font.pixelSize: Variables.fontSize * 0.9
                color: root.confirmDeactivation && !root.activating ? Variables.buttonColor : Variables.iconColor
                rotation: root.activating ? spinIcon.spinAngle : 0

                property real spinAngle: 0
                RotationAnimation on spinAngle {
                    id: spinIcon
                    running: root.activating
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 1600
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.activating
                    ? "linux-activation.service — remote attestation in progress"
                    : "Deactivation queued — the watermark will be restored"
                color: root.confirmDeactivation && !root.activating ? Variables.buttonColor : Variables.textColor
                font.pixelSize: Variables.fontSize * 0.64
                elide: Text.ElideRight
            }

            Text {
                text: root.activating ? root.formatUptime() : ""
                visible: root.activating
                color: Variables.iconColor
                font.family: "monospace"
                font.pixelSize: Variables.fontSize * 0.64
            }
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        visible: root.licenseError
        text: "That key is not legitimate enough. Use five groups of five letters or digits."
        color: Variables.buttonColor
        font.pixelSize: Variables.fontSize * 0.62
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Variables.settingsControlGap

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Variables.settingsActivationProgressHeight
            radius: height / 2
            color: Variables.uiColor
            border.color: Variables.borderColor
            border.width: Variables.borderWidth

            Rectangle {
                x: parent.border.width
                y: parent.border.width
                height: parent.height - parent.border.width * 2
                width: (parent.width - parent.border.width * 2) * root.progressValue
                radius: height / 2
                color: root.statusPhase === "warn" ? Variables.buttonColor : Variables.iconColor

                Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
            }
        }

        Text {
            Layout.preferredWidth: Variables.scaled(44)
            text: Math.round(root.progressValue * 100) + "%"
            color: root.activating ? Variables.iconColor : Variables.textColor
            opacity: root.activating ? 1.0 : 0.5
            font.family: "monospace"
            font.pixelSize: Variables.fontSize * 0.6
            horizontalAlignment: Text.AlignRight

            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }

    Rectangle {
        id: activationButton
        readonly property bool primary: Variables.activateLinux && !root.activating
        readonly property bool confirmState: root.confirmDeactivation
        readonly property bool hovered: activationMouse.containsMouse && !root.activating

        Layout.fillWidth: true
        Layout.preferredHeight: Variables.settingsActivationButtonHeight
        radius: height / 2
        opacity: root.activating ? 0.75 : 1.0
        color: primary
            ? (hovered ? Qt.lighter(Variables.iconColor, 1.1) : Variables.iconColor)
            : confirmState
                ? (hovered ? Variables.buttonColor : Variables.uiColor)
                : hovered ? Variables.iconColor : Variables.uiColor
        border.color: primary
            ? Variables.iconColor
            : confirmState ? Variables.buttonColor
            : hovered ? Variables.buttonColor : Variables.borderColor
        border.width: Variables.borderWidth
        activeFocusOnTab: true
        scale: activationMouse.pressed ? 0.97 : 1.0

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }
        Behavior on opacity { NumberAnimation { duration: 140 } }
        Behavior on scale {
            NumberAnimation {
                duration: activationMouse.pressed ? 90 : 220
                easing.type: activationMouse.pressed ? Easing.OutCubic : Easing.OutBack
                easing.overshoot: 1.6
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.activating ? "Activating…"
                : !Variables.activateLinux ? root.confirmDeactivation ? "Confirm deactivation" : "Deactivate Linux"
                : "Activate Linux"
            font.pixelSize: Variables.fontSize * 0.75
            font.weight: Font.DemiBold
            color: activationButton.primary ? Variables.uiColor
                : activationButton.confirmState
                    ? (activationButton.hovered ? Variables.uiColor : Variables.buttonColor)
                : activationButton.hovered ? Variables.uiColor : Variables.textColor

            Behavior on color { ColorAnimation { duration: 140 } }
        }

        MouseArea {
            id: activationMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.activating ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: {
                if (!Variables.activateLinux) {
                    if (root.confirmDeactivation)
                        root.deactivate()
                    else
                        root.confirmDeactivation = true
                } else if (!root.activating)
                    root.beginActivation()
                activationButton.forceActiveFocus()
            }
        }

        SettingsToolTip {
            visible: activationMouse.containsMouse
            text: Variables.activateLinux
                ? "Enter a valid-looking licence key, then begin activation."
                : root.confirmDeactivation
                    ? "Confirm to bring the Activate Linux watermark back."
                    : "Deactivate Linux and restore the Activate Linux watermark."
        }
    }
}
