import QtQuick
import "../../layout"
import ".."

Item {
    id: pageRoot

    required property var controller

    anchors.fill: parent

    visible:
        controller.selectedTab === "emoji"

    // =================================
    // PUBLIC SEARCH FOCUS
    // =================================

    function focusSearch() {
        if (
            !controller.active
            || controller.selectedTab !== "emoji"
            || controller.layoutPickerOpen
        ) {
            return
        }

        emojiSearchInput.forceActiveFocus()
    }

    // =================================
            // EMOJI PAGE
            // =================================
                // Header
                Column {
                    id: emojiHeading

                    x: 0
                    y: 0

                    width: parent.width
                    height: 38

                    spacing: 3

                    Text {
                        textFormat: Text.PlainText
                        text: "Emoji"
                        height: 20

                        color: controller.settings.popupColors.input.text

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.Medium
                    }

                    Text {
                        textFormat: Text.PlainText
                        text: controller.emojiCount + " available emoji"
                        height: 12

                        color: controller.settings.popupColors.input.secondaryText

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11
                    }
                }

                // Search field
                Rectangle {
                    id: emojiSearchBox

                    y: 43

                    width: parent.width
                    height: 34

                    radius: controller.cardRadius
                    color: controller.settings.popupColors.input.card

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10

                        spacing: 8

                        Item {
                            width: controller.settings.inputPopupSearchIconSize
                            height: parent.height

                            AdaptiveIcon {
                                settings: controller.settings

                                anchors.centerIn: parent

                                width: controller.settings.inputPopupSearchIconSize
                                height: controller.settings.inputPopupSearchIconSize

                                source: controller.settings.inputIconSource("search")

                                tintColor: controller.settings.popupColors.input.secondaryText

                                fillMode: Image.PreserveAspectFit
                            }
                        }

                        TextInput {
                            id: emojiSearchInput

                            focus:
                                controller.active
                                && controller.selectedTab === "emoji"
                                && !controller.layoutPickerOpen

                            selectionColor: controller.settings.popupColors.input.accent
                            selectedTextColor: controller.settings.textOnAccentColor

                            activeFocusOnPress: true
                            selectByMouse: true
                            cursorVisible: activeFocus

                            width: parent.width - 25
                            height: parent.height

                            text: controller.emojiSearch

                            color: controller.settings.popupColors.input.text

                            font.family: controller.settings.fontFamily
                            font.pixelSize: 11

                            verticalAlignment: TextInput.AlignVCenter

                            onTextChanged:
                                controller.emojiSearch = text

                            Text {
                                textFormat: Text.PlainText
                                anchors.fill: parent

                                text: "Search emoji"

                                color: controller.settings.popupColors.input.secondaryText

                                font: emojiSearchInput.font

                                verticalAlignment: Text.AlignVCenter

                                visible:
                                    emojiSearchInput.text.length === 0
                            }
                        }
                    }
                }

                // Recent emoji
                Row {
                    id: recentEmojiRow

                    y: 86

                    width: parent.width
                    height: 35

                    spacing: 5

                    Text {
                        textFormat: Text.PlainText
                        text: "Recent"

                        color: controller.settings.popupColors.input.secondaryText

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11

                        height: parent.height

                        verticalAlignment: Text.AlignVCenter
                    }

                    Repeater {
                        model: controller.recentEmojis.slice(0, 7)

                        delegate: Rectangle {
                            id: recentItem

                            required property string modelData                          

                            width: 32
                            height: 32

                            radius: 10

                            color: recentHover.hovered
                                ? controller.settings.popupColors.input.hover
                                : "transparent"

                            Text {
                                textFormat: Text.PlainText
                                anchors.centerIn: parent

                                text: recentItem.modelData

                                color: controller.settings.popupColors.input.text

                                font.family: "Noto Color Emoji"
                                font.pixelSize: 19
                            }

                            HoverHandler {
                                id: recentHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped:
                                    controller.copyEmoji(recentItem.modelData)
                            }

                        }
                    }
                }

                // Category strip
                Flickable {
                    id: categoryFlick

                    layer.enabled: categoryFlickEdgeMask.active
                    layer.effect: categoryFlickEdgeMask.effect

                    y: 126

                    width: parent.width
                    height: 30

                    clip: true

                    contentWidth: categoryRow.implicitWidth
                    contentHeight: height

                    flickableDirection: Flickable.HorizontalFlick

                    Row {
                        id: categoryRow

                        spacing: 5

                        Repeater {
                            model: controller.groups

                            delegate: Rectangle {
                                id: categoryItem

                                required property string modelData

                                width: categoryLabel.implicitWidth + 18
                                height: 26

                                radius: 10

                                color:
                                    controller.selectedEmojiGroup === modelData
                                    ? controller.settings.popupColors.input.selected
                                    : controller.settings.popupColors.input.card

                                Text {
                                    textFormat: Text.PlainText
                                    id: categoryLabel

                                    anchors.centerIn: parent

                                    text: categoryItem.modelData

                                    color: controller.settings.popupColors.input.text

                                    font.family: controller.settings.fontFamily
                                    font.pixelSize: 10
                                }

                                TapHandler {
                                    onTapped: {
                                        controller.selectedEmojiGroup =
                                            categoryItem.modelData
                                    }
                                }
                            }
                        }
                    }
                }

                // Alpha mask (R57): dissolves into any background, unlike the old
                // painted strips of one surface colour.
                ScrollEdgeMask {
                    id: categoryFlickEdgeMask

                    view: categoryFlick
                    horizontal: true
                    fadeSize: controller.settings.inputPopupEdgeFadeSize
                    strength: controller.settings.inputPopupEdgeFadeStrength
                }

                // Emoji grid
                GridView {
                    id: emojiGrid

                    layer.enabled: emojiGridEdgeMask.active
                    layer.effect: emojiGridEdgeMask.effect

                    y: 164

                    width: parent.width
                    height: parent.height - y

                    clip: true

                    cellWidth: controller.settings.inputPopupEmojiCellSize
                    cellHeight: controller.settings.inputPopupEmojiCellSize

                    model: controller.filteredEmojis

                    delegate: Item {
                        id: emojiCell

                        required property var modelData

                        width: emojiGrid.cellWidth
                        height: emojiGrid.cellHeight

                        Rectangle {
                            anchors.centerIn: parent

                            width: 36
                            height: 36

                            radius: 10

                            color: emojiHover.hovered
                                ? controller.settings.popupColors.input.hover
                                : "transparent"

                            Text {
                                textFormat: Text.PlainText
                                anchors.centerIn: parent

                                text: emojiCell.modelData.emoji

                                color: controller.settings.popupColors.input.text

                                font.family: "Noto Color Emoji"
                                font.pixelSize: 23
                            }

                            HoverHandler {
                                id: emojiHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped:
                                    controller.copyEmoji(
                                        emojiCell.modelData.emoji
                                    )
                            }
                        }
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent

                        visible: controller.filteredEmojis.length === 0

                        text: "No emoji found"

                        color: controller.settings.popupColors.input.secondaryText

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11
                    }
                }

                // Alpha mask (R57): dissolves into any background, unlike the old
                // painted strips of one surface colour.
                ScrollEdgeMask {
                    id: emojiGridEdgeMask

                    view: emojiGrid
                    fadeSize: controller.settings.inputPopupEdgeFadeSize
                    strength: controller.settings.inputPopupEdgeFadeStrength
                }
            }
        
    