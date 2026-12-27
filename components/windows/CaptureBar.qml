import QtQuick
import "../theme"
import "../layout"
import "../data/Capture.js" as Capture

// The bar itself, as on a Mac: close, three ways to take a photo, three to
// record, the options and the button that does it.
Item {
    id: root

    required property var settings
    required property var manager

    property bool optionsOpen: false
    signal optionsRequested()

    // The middle of the options button, for the menu over it.
    readonly property real optionsX: row.x + optionsButton.x + optionsButton.width / 2

    readonly property var colours: root.settings.islandColors.common
    readonly property bool stops: root.manager.recording && root.manager.mode.kind === "video"

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 60

    ShellSurface {
        anchors.fill: parent
        settings: root.settings
        solid: root.settings.popupColors.common.surface
        radius: 20
        border.color: root.colours.outlineVariant
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
    }

    component Divider: Rectangle {
        width: 1
        height: 28
        color: root.colours.outlineVariant
        anchors.verticalCenter: parent.verticalCenter
    }

    component Key: Item {
        id: key

        property string label: ""
        property bool chosen: false
        property alias hovered: keyArea.containsMouse
        signal clicked()

        width: 44
        height: 40
        anchors.verticalCenter: parent.verticalCenter

        Accessible.role: Accessible.Button
        Accessible.name: key.label
        Accessible.checked: key.chosen
        Accessible.onPressAction: key.clicked()

        SmoothRectangle {
            anchors.fill: parent
            radius: 12
            smoothness: root.settings.cornerSmoothness
            color: keyArea.pressed || key.chosen ? root.colours.pressed : keyArea.containsMouse ? root.colours.hover : "transparent"
        }

        MouseArea {
            id: keyArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: key.clicked()
            onContainsMouseChanged: tip.show(containsMouse ? key : null)
        }
    }

    Row {
        id: row

        anchors.centerIn: parent
        height: parent.height
        spacing: 6

        Key {
            width: 36
            label: "Close"
            onClicked: root.manager.close()

            AdaptiveIcon {
                anchors.centerIn: parent
                width: 16
                height: 16
                settings: root.settings
                source: root.settings.inputIconSource("close")
                tintColor: root.colours.text
            }
        }

        Divider {}

        Repeater {
            model: Capture.MODES

            Row {
                id: slot

                required property var modelData
                required property int index

                height: row.height
                spacing: 6

                Divider { visible: slot.index === 3 }

                Key {
                    label: slot.modelData.label
                    chosen: root.manager.modeId === slot.modelData.id
                    onClicked: root.manager.choose(slot.modelData.id)

                    CaptureGlyph {
                        anchors.centerIn: parent
                        what: slot.modelData.what
                        records: slot.modelData.kind === "video"
                        color: parent.chosen ? root.colours.accent : root.colours.text
                        behind: root.settings.popupColors.common.surface
                    }
                }
            }
        }

        Divider {}

        Key {
            id: optionsButton

            label: "Options"
            width: optionsText.implicitWidth + 40
            chosen: root.optionsOpen
            onClicked: root.optionsRequested()

            Text {
                textFormat: Text.PlainText
                id: optionsText
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Options"
                color: root.colours.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(13)
            }

            AdaptiveIcon {
                x: parent.width - width - 10
                anchors.verticalCenter: parent.verticalCenter
                width: 12
                height: 12
                rotation: root.optionsOpen ? 0 : 180
                settings: root.settings
                source: root.settings.settingsIconSource("chevron-down")
                tintColor: root.colours.secondaryText
            }
        }

        Item {
            id: takeButton

            readonly property bool possible: root.stops || root.manager.canTake

            width: takeText.implicitWidth + 32
            height: 40
            anchors.verticalCenter: parent.verticalCenter
            opacity: possible ? 1 : 0.5

            Accessible.role: Accessible.Button
            Accessible.name: takeText.text
            Accessible.onPressAction: root.manager.take()

            SmoothRectangle {
                anchors.fill: parent
                radius: 12
                smoothness: root.settings.cornerSmoothness
                color: root.stops ? root.colours.error : root.colours.accent
                opacity: takeArea.pressed ? 0.8 : takeArea.containsMouse ? 0.9 : 1
            }

            Text {
                textFormat: Text.PlainText
                id: takeText
                anchors.centerIn: parent
                text: root.stops ? "Stop" : root.manager.mode.kind === "video" ? "Record" : "Capture"
                color: root.colours.textOnAccent
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(13)
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: takeArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.manager.take()
            }
        }
    }

    // What a button does, over it.
    Rectangle {
        id: tip

        property Item of: null

        function show(item) {
            tip.of = item !== null && item.label !== "Options" ? item : null
        }

        visible: tip.of !== null && !root.optionsOpen && root.manager.hint === ""
        x: tip.of !== null ? Math.round(tip.of.mapToItem(root, tip.of.width / 2, 0).x - width / 2) : 0
        y: -height - 10
        width: tipText.implicitWidth + 20
        height: 26
        radius: 13
        color: "#C0000000"

        Text {
            textFormat: Text.PlainText
            id: tipText
            anchors.centerIn: parent
            text: tip.of !== null ? tip.of.label : ""
            color: "white"
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
        }
    }
}
