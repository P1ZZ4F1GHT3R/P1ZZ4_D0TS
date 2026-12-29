import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../"
import "colorParser.js" as ColorParser

Rectangle {
    id: root

    property var model: null
    property int currentIndex: 0
    property string searchText: ""

    readonly property var entry: {
        if (!model || model.count === 0) return null
        const idx = Math.max(0, Math.min(currentIndex, model.count - 1))
        return model.get(idx)
    }
    readonly property bool isImage: Boolean(entry) && String(entry.extraData || "").length > 0
    readonly property string detailText: entry ? String(entry.displayTitle || "") : ""
    readonly property int entryPosition: model && model.count > 0
        ? Math.max(0, Math.min(currentIndex, model.count - 1)) + 1 : 0
    readonly property var colors: ColorParser.parseColors(detailText)

    opacity: visible ? 1.0 : 0.0

    radius: Variables.radius
    color: Variables.backgroundColorUI
    border.color: Variables.borderColor
    border.width: Variables.borderWidth

    Behavior on opacity {
        NumberAnimation { duration: Variables.fadeAnimation; easing.type: Easing.OutCubic }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Variables.borderWidth + Variables.spacing * 1.25
        spacing: Variables.spacing * 0.75

        RowLayout {
            Layout.fillWidth: true
            spacing: Variables.spacing * 0.75

            Text {
                text: root.isImage ? "\uF03E" : "\uF0F6"
                color: Variables.iconColor
                font.pixelSize: Variables.fontSize * 1.1
            }

            Text {
                Layout.fillWidth: true
                text: root.entry
                    ? (root.isImage
                        ? "Image (" + (root.entry.extraData || "") + ")"
                        : "Text")
                    : "Clipboard"
                color: Variables.textColor
                font.pixelSize: Variables.fontSize * 0.85
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                visible: root.entryPosition > 0
                text: root.entryPosition + " / " + (root.model ? root.model.count : 0)
                color: Variables.textColor
                opacity: 0.6
                font.pixelSize: Variables.fontSize * 0.78
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: root.colors.length > 0 && !root.isImage
            spacing: Variables.spacing * 0.75

            Repeater {
                model: root.colors

                delegate: ColumnLayout {
                    width: Variables.fontSize * 4.5
                    spacing: Variables.spacing * 0.25

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Variables.fontSize * 2.6
                        radius: Variables.spacing * 0.5
                        color: Qt.rgba(modelData.r / 255, modelData.g / 255, modelData.b / 255, modelData.a)
                        border.color: Variables.borderColor
                        border.width: Variables.borderWidth

                        ToolTip.visible: swatchMouse.containsMouse
                        ToolTip.text: modelData.source
                        ToolTip.delay: 300

                        MouseArea {
                            id: swatchMouse
                            anchors.fill: parent
                            hoverEnabled: true
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: modelData.source
                        color: Variables.textColor
                        opacity: 0.7
                        font.pixelSize: Variables.fontSize * 0.62
                        elide: Text.ElideMiddle
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Text {
                anchors.centerIn: parent
                visible: !root.entry
                text: root.searchText.trim().length > 0 ? "No matches" : "Clipboard is empty"
                color: Variables.textColor
                opacity: 0.55
                font.pixelSize: Variables.fontSize * 0.9
            }

            Image {
                anchors.fill: parent
                anchors.margins: Variables.spacing * 0.5
                visible: root.entry && root.isImage
                source: root.entry && root.entry.displayIcon
                        && root.entry.displayIcon.startsWith("/")
                    ? "file://" + root.entry.displayIcon.replace(/_s\./, ".")
                    : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            Flickable {
                anchors.fill: parent
                visible: root.entry && !root.isImage
                clip: true
                contentWidth: width
                contentHeight: previewText.contentHeight
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds

                Text {
                    id: previewText
                    width: parent.width
                    text: root.detailText
                    color: Variables.textColor
                    font.pixelSize: Variables.fontSize * 0.9
                    wrapMode: Text.WrapAnywhere
                    textFormat: Text.PlainText
                    verticalAlignment: Text.AlignTop
                }

                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Enter to paste"
            color: Variables.textColor
            opacity: 0.45
            font.pixelSize: Variables.fontSize * 0.72
        }
    }
}
