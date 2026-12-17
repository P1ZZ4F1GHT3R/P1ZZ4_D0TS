import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../"

RowLayout {
    id: root
    spacing: Variables.spacing
    implicitWidth: parent ? parent.width : 300
    implicitHeight: Variables.settingsSliderControlHeight

    property string label: ""
    property string description: ""
    property real sliderValue: 0
    property real fromValue: 0
    property real toValue: 100
    property real valueFactor: 1
    property string valueSuffix: ""
    property real stepSize: 1
    signal valueChanged(real newValue)

    function normalisedValue(rawValue) {
        const value = Number(rawValue)
        if (!isFinite(value))
            return Math.round(slider.value)
        return Math.round(Math.max(fromValue, Math.min(toValue, value)))
    }

    function commitValue(rawValue) {
        const value = normalisedValue(rawValue)
        root.valueChanged(value * root.valueFactor)
    }

    // Keep the slider in sync with external changes (presets, reset button,
    // another card writing the same setting). Skipped while the user is
    // dragging or typing so the interaction is never yanked back.
    Connections {
        target: root
        function onSliderValueChanged() {
            if (!slider.pressed && !valueField.activeFocus)
                slider.value = root.sliderValue / root.valueFactor
        }
    }

    ColumnLayout {
        Layout.preferredWidth: Variables.settingsControlLabelWidth
        Layout.maximumWidth: Variables.settingsControlLabelMaxWidth
        Layout.fillWidth: true
        spacing: Variables.settingsControlTextSpacing

        Text {
            text: root.label
            Layout.fillWidth: true
            font.pixelSize: Variables.fontSize * 0.9
            font.weight: Font.DemiBold
            color: Variables.textColor
            elide: Text.ElideRight
        }

        Text {
            visible: root.description.length > 0
            text: root.description
            Layout.fillWidth: true
            font.pixelSize: Variables.fontSize * 0.68
            color: Variables.textColor
            opacity: 0.78
            wrapMode: Text.WordWrap
        }
    }

    // While dragging, only move the visual; commit throttled to one-shot per 250 ms
    Timer {
        id: dragCommitTimer
        interval: 250
        onTriggered: root.commitValue(slider.value)
    }

    Slider {
        id: slider

        readonly property real pillTrackHeight: Variables.scaled(14)
        property real pillHandleWidth: pressed ? Variables.scaled(4) : Variables.scaled(5)
        property real pillHandleHeight: pressed ? Variables.scaled(26) : Variables.scaled(22)
        readonly property real pillTrackGap: Variables.scaled(4)
        readonly property real pillInnerCorner: Variables.scaled(4)
        property real smoothVisualPos: visualPosition

        Behavior on pillHandleWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on pillHandleHeight {
            NumberAnimation {
                duration: 220
                easing.type: pressed ? Easing.OutCubic : Easing.OutBack
                easing.overshoot: 1.6
            }
        }
        Behavior on smoothVisualPos {
            enabled: !slider.pressed
            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
        }

        Layout.fillWidth: true
        Layout.preferredHeight: Variables.scaled(28)
        padding: 0
        from: root.fromValue
        to: root.toValue
        stepSize: root.stepSize
        value: root.sliderValue / root.valueFactor
        hoverEnabled: true

        Component.onCompleted: slider.value = root.sliderValue / root.valueFactor

        onMoved: {
            if (!valueField.activeFocus)
                valueField.text = Math.round(value).toString()
            dragCommitTimer.restart()
        }
        onPressedChanged: {
            if (!pressed) {
                dragCommitTimer.stop();
                root.commitValue(value);
            }
        }

        SettingsToolTip {
            visible: slider.hovered && !slider.pressed && !valueField.activeFocus
            text: "Drag to adjust " + root.label + ", or type an exact value from "
                + Math.ceil(root.fromValue) + " to " + Math.floor(root.toValue) + "."
        }

        background: Item {
            x: slider.leftPadding
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            implicitWidth: Variables.settingsSliderTrackWidth
            implicitHeight: slider.pillTrackHeight
            width: slider.availableWidth
            height: implicitHeight

            readonly property real handleLeft: slider.smoothVisualPos * (width - slider.pillHandleWidth)
            readonly property real activeRight: Math.max(0, handleLeft - slider.pillTrackGap)
            readonly property real inactiveLeft: Math.min(width, handleLeft + slider.pillHandleWidth + slider.pillTrackGap)

            Rectangle {
                anchors.left: parent.left
                height: parent.height
                width: parent.activeRight
                visible: width > 1
                topLeftRadius: height / 2
                bottomLeftRadius: height / 2
                topRightRadius: slider.pillInnerCorner
                bottomRightRadius: slider.pillInnerCorner
                color: Variables.iconColor

                Behavior on color { ColorAnimation { duration: 160 } }
            }

            Rectangle {
                x: parent.inactiveLeft
                height: parent.height
                width: Math.max(0, parent.width - parent.inactiveLeft)
                visible: width > 1
                topLeftRadius: slider.pillInnerCorner
                bottomLeftRadius: slider.pillInnerCorner
                topRightRadius: height / 2
                bottomRightRadius: height / 2
                color: Variables.uiColor

                Behavior on color { ColorAnimation { duration: Variables.fadeAnimation } }
            }
        }

        handle: Rectangle {
            x: slider.leftPadding + slider.smoothVisualPos * (slider.availableWidth - width)
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            implicitWidth: slider.pillHandleWidth
            implicitHeight: slider.pillHandleHeight
            width: implicitWidth
            height: implicitHeight
            radius: width / 2
            color: slider.pressed ? Qt.lighter(Variables.iconColor, 1.15) : Variables.iconColor

            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    // Mirror the slider into the field whenever the user is not typing.
    Connections {
        target: slider
        function onValueChanged() {
            if (!valueField.activeFocus)
                valueField.text = Math.round(slider.value).toString()
        }
    }

    RowLayout {
        Layout.preferredWidth: Variables.settingsValueFieldWidth
            + (root.valueSuffix.length > 0 ? Variables.settingsValueSuffixWidth : 0)
        spacing: Variables.settingsControlTextSpacing

        TextField {
            id: valueField
            Layout.preferredWidth: Variables.settingsValueFieldWidth
            Layout.preferredHeight: Variables.settingsValueFieldHeight
            text: Math.round(slider.value).toString()
            font.pixelSize: Variables.fontSize * 0.8
            color: Variables.textColor
            selectedTextColor: Variables.uiColor
            selectionColor: Variables.iconColor
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator {
                bottom: Math.ceil(root.fromValue)
                top: Math.floor(root.toValue)
            }

            background: Rectangle {
                color: Variables.uiColor
                radius: Variables.settingsInputRadius
                border.color: valueField.activeFocus ? Variables.iconColor : Variables.borderColor
                border.width: Variables.borderWidth

                Behavior on border.color { ColorAnimation { duration: Variables.fadeAnimation } }
            }

            // Live: every valid keystroke moves the slider and commits the value.
            onTextEdited: {
                if (text.length === 0)
                    return
                const raw = Number(text)
                if (!isFinite(raw))
                    return
                const clamped = root.normalisedValue(raw)
                slider.value = clamped
                root.valueChanged(clamped * root.valueFactor)
            }

            onEditingFinished: {
                if (activeFocus) {
                    dragCommitTimer.stop()
                    root.commitValue(text)
                    valueField.text = Math.round(slider.value).toString()
                }
            }

            SettingsToolTip {
                visible: valueField.hovered && !valueField.activeFocus
                text: "Type an exact value for " + root.label + " from "
                    + Math.ceil(root.fromValue) + " to " + Math.floor(root.toValue) + "."
            }
        }

        Text {
            visible: root.valueSuffix.length > 0
            text: root.valueSuffix.trim()
            font.pixelSize: Variables.fontSize * 0.68
            color: Variables.textColor
            opacity: 0.78
        }
    }
}
