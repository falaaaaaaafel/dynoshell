
import QtQuick
import "../../layout"
import "../../animations"

Item {
    id: pageRoot

    required property var controller

    anchors.fill: parent

    visible:
        controller.selectedTab === "keyboard"

    enabled:
        !controller.layoutPickerOpen

    opacity:
        controller.layoutPickerOpen ? 0 : 1

    Behavior on opacity {
        enabled:
            controller.settings.motion.global.motionEnabled
            && controller.settings.motion.inputPopup.enabled

        IslandTransitionAnimation {
            settings: controller.settings
            channel: "input-popup-fade"
        }
    }
    // =================================
    // KEYBOARD INPUT PAGE
    // =================================
    Column {
        anchors.fill: parent
        spacing: 12

        // Heading
        Column {
        width: parent.width
        spacing: 3

            Text {
                textFormat: Text.PlainText
                text: "Keyboard input"

                color: controller.settings.popupColors.input.text

                font.family: controller.settings.fontFamily
                font.pixelSize: 17
                font.weight: Font.Medium
            }

            Text {
                textFormat: Text.PlainText
                text: "Manage your active keyboard layout"

                color: controller.settings.popupColors.input.secondaryText

                font.family: controller.settings.fontFamily
                font.pixelSize: 11
            }
        }

        // Active layout card
        Rectangle {
            width: parent.width
            height: 94

            radius: 10

        color: controller.settings.popupColors.input.card

        Row {
            anchors.fill: parent
            anchors.margins: 13

            spacing: 12

            Rectangle {
                width: 56
                height: 56

                radius: 10

                color: controller.settings.popupColors.input.hover

                anchors.verticalCenter: parent.verticalCenter

                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent

                    text: controller.inputManager.keyboardLayoutCode

                    color: controller.settings.popupColors.input.accent

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 20
                    font.weight: Font.Bold
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter

                spacing: 5

                Text {
                    textFormat: Text.PlainText
                    text: "Active layout"

                    color: controller.settings.popupColors.input.secondaryText

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 11
                }

                Text {
                    textFormat: Text.PlainText
                    text: controller.inputManager.activeLayoutLabel

                    color: controller.settings.popupColors.input.text

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }

                Text {
                    textFormat: Text.PlainText
                    text: controller.inputManager.keyboardName || "Keyboard device"

                    color: controller.settings.popupColors.input.secondaryText

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 11

                    elide: Text.ElideRight
                    width: pageRoot.width - 110
                }
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        text: "Available layouts"

        color: controller.settings.popupColors.input.text

        font.family: controller.settings.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    // Layout options
    Column {
        width: parent.width
        spacing: 7

        Repeater {
            model: controller.inputManager.configuredLayouts

            delegate: Rectangle {
                id: layoutItem

                required property string modelData
                required property int index

                width: parent.width
                height: 50

                radius: 10

                readonly property bool selected:
                index === controller.inputManager.activeLayoutIndex

                color: selected
                    ? controller.settings.popupColors.input.selected
                    : layoutHover.hovered
                    ? controller.settings.popupColors.input.hover
                    : controller.settings.popupColors.input.card

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    spacing: 10

                    Text {
                        textFormat: Text.PlainText
                        width: 35
                        height: parent.height

                        text:
                            controller.inputManager.codeForLayout(
                            layoutItem.modelData
                        )

                        color: controller.settings.popupColors.input.accent

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Bold

                        verticalAlignment: Text.AlignVCenter
                    }

                    // Fills the row, so the check mark sits at the right edge.
                    Text {
                        textFormat: Text.PlainText
                        width: Math.max(0, parent.width - 35 - 15 - parent.spacing * 2)
                        height: parent.height

                        text:
                        controller.inputManager.layoutTitle(
                            layoutItem.modelData
                        )

                        color: controller.settings.popupColors.input.text

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 13
                        font.weight: layoutItem.selected ? Font.Medium : Font.Normal
                        elide: Text.ElideRight

                        verticalAlignment: Text.AlignVCenter
                    }

                    AdaptiveIcon {
                        settings: controller.settings
                        tintColor: controller.settings.popupColors.input.text

                        width: 15
                        height: 15

                        anchors.verticalCenter: parent.verticalCenter

                        visible: layoutItem.selected

                        source:
                            controller.settings.inputIconSource("check")
                    }
                }

                HoverHandler {
                    id: layoutHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped:
                        controller.inputManager.switchToLayout(
                            layoutItem.index
                        )
                    }
                }
            }
        }

        // ADD KEYBOARD INPUT
        Rectangle {
            width: parent.width
            height: 38

            radius: 10

            color: controller.settings.popupColors.input.card

            opacity:
                controller.inputManager.layoutConfigBusy
                ? 0.5
                : 1

            Row {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12

                spacing: 9

                Item {
                    width: controller.settings.inputPopupSearchIconSize
                    height: parent.height

                    AdaptiveIcon {
                        settings: controller.settings

                        anchors.centerIn: parent

                        width: controller.settings.inputPopupSearchIconSize
                        height: controller.settings.inputPopupSearchIconSize

                        source: controller.settings.inputIconSource("add")

                        tintColor: controller.settings.popupColors.input.accent

                        fillMode: Image.PreserveAspectFit
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    height: parent.height

                    text: "Add keyboard input"

                    color: controller.settings.popupColors.input.accent

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium

                    verticalAlignment: Text.AlignVCenter
                }
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: !controller.inputManager.layoutConfigBusy

                onTapped: {
                    controller.layoutSearch = ""
                    controller.layoutPickerOpen = true
                }
            }
        }

        Item {
            width: 1
            height: 1
        }

        // Only a result or a problem of the last change; the button above
        // already says what it does.
        Text {
            textFormat: Text.PlainText
            visible: text !== ""
            text: controller.inputManager.layoutUpdateMessage || ""

            color: controller.settings.popupColors.input.secondaryText

            font.family: controller.settings.fontFamily
            font.pixelSize: 12

            wrapMode: Text.WordWrap
            width: parent.width
        }
    }
}

