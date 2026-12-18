import QtQuick
import "../layout"
import "../animations/containers"

Item {
    id: root

    required property var settings
    required property var powerManager

    property real sharedSurfaceParentRadius:
        settings.powerPopupRadius

    property real sharedSurfaceSideInset: 0
    property bool active: false

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(
            sharedSurfaceParentRadius,
            sharedSurfaceSideInset,
            width,
            height
        )

    implicitWidth: settings.powerPopupWidth
    implicitHeight: settings.powerPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // POWER MODE
    // =================================

    readonly property string currentModeLabel:
        powerManager.activeMode === "lite"
        ? "Lite"
        : powerManager.activeMode === "eco"
          ? "Eco"
          : powerManager.activeMode === "max"
            ? "Max"
            : "System default"

    function modeTitle(mode) {
        switch (mode) {
        case "lite": return "Lite"
        case "eco": return "Eco"
        case "max": return "Max"
        default: return "Unknown"
        }
    }

    function modeDescription(mode) {
        switch (mode) {
        case "lite": return "Balanced"
        case "eco": return "Saver"
        case "max": return "Performance"
        default: return ""
        }
    }

    function activateMode(mode) {
        if (!powerManager.setMode(mode))
            console.warn("[Power] Unable to activate:", mode)
    }

    readonly property real batteryProgress:
        Math.max(
            0,
            Math.min(
                100,
                powerManager.batteryPercentage
            )
        ) / 100

    // =================================
    // MAIN SURFACE
    // =================================

    Rectangle {
        anchors.fill: parent

        radius: root.sharedSurfaceRadius

        color: root.settings.popupColors.power.surface

        border.width:
            root.settings.surfaceOutlineEnabled
            ? root.settings.surfaceOutlineWidth
            : 0

        border.color: root.settings.surfaceOutlineColor
    }

    // =================================
    // CONTENT MOTION
    // =================================

    MotionReveal {
        id: powerContentReveal

        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "popup"

        Column {
            anchors.fill: parent

        anchors.margins:
            root.settings.powerContentPadding

        spacing: root.settings.powerPopupSectionSpacing

        // ---------------------------------
        // HEADER
        // ---------------------------------

        Item {
            width: parent.width
            height: 26

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                text: "Power management"

                color: root.settings.popupColors.power.text

                font.family: root.settings.fontFamily
                font.pixelSize: 17
                font.weight: Font.Medium
            }

            Text {
                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                text: root.currentModeLabel

                color: root.settings.popupColors.power.accent

                font.family: root.settings.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        // ---------------------------------
        // POWER MODE TITLE
        // ---------------------------------

        Item {
            width: parent.width
            height: 18

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                text: "Power mode"

                color: root.settings.popupColors.power.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: 11
            }
        }

        // ---------------------------------
        // POWER MODE CARDS
        // ---------------------------------

        Row {
            id: modeRow

            width: parent.width
            height: root.settings.powerModeTileHeight

            spacing: root.settings.powerModeTileSpacing

            Repeater {
                model: ["lite", "eco", "max"]

                delegate: Rectangle {
                    id: modeCard

                    required property string modelData

                    readonly property bool selected:
                        root.powerManager.activeMode === modelData

                    readonly property bool available:
                        modelData !== "max"
                        || root.powerManager.maxModeAvailable

                    width:
                        (
                            modeRow.width
                            - root.settings.powerModeTileSpacing * 2
                        ) / 3

                    height: modeRow.height

                    radius: 10
        
                    color: selected
                        ? root.settings.popupColors.power.selectedCard
                        : cardHover.hovered
                            ? root.settings.popupColors.power.cardHover
                            : root.settings.popupColors.power.card

                    opacity: available ? 1 : 0.42

                    Column {
                        anchors.centerIn: parent

                        spacing: 4

                        AdaptiveIcon {
                            settings: root.settings

                            anchors.horizontalCenter: parent.horizontalCenter

                            width: 23
                            height: 23

                            source:
                                root.settings.powerModeIconSource(
                                    modeCard.modelData
                                )

                            tintColor: modeCard.selected
                                ? root.settings.popupColors.power.selectedContent
                                : root.settings.popupColors.power.text

                            fillMode: Image.PreserveAspectFit
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.horizontalCenter: parent.horizontalCenter

                            text:
                                root.modeTitle(modeCard.modelData)

                            color: modeCard.selected
                                ? root.settings.popupColors.power.selectedContent
                                : root.settings.popupColors.power.text

                            font.family: root.settings.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.horizontalCenter: parent.horizontalCenter

                            text: modeCard.available
                                ? root.modeDescription(modeCard.modelData)
                                : "Unavailable"

                            color: modeCard.selected
                                ? root.settings.popupColors.power.selectedContent
                                : root.settings.popupColors.power.secondaryText

                            font.family: root.settings.fontFamily
                            font.pixelSize: 9
                        }
                    }

                    HoverHandler {
                        id: cardHover

                        enabled: modeCard.available

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        enabled: modeCard.available

                        onTapped:
                            root.activateMode(modeCard.modelData)
                    }
                }
            }
        }

        // ---------------------------------
        // BATTERY TITLE
        // ---------------------------------

        Item {
            width: parent.width
            height: 18

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                text: "Battery"

                color: root.settings.popupColors.power.text

                font.family: root.settings.fontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
            }
        }

        // ---------------------------------
        // BATTERY INFORMATION CARD
        // ---------------------------------

        Rectangle {
            width: parent.width
            height: 162

            radius: 10

            color: root.settings.popupColors.power.card

            Column {
                anchors.fill: parent

                anchors.margins: 11

                spacing: 5

                // BATTERY PERCENTAGE

                Row {
                    width: parent.width
                    height: 42

                    spacing: 9

                    BatteryIcon {
                        settings: root.settings

                        height: 22

                        anchors.verticalCenter: parent.verticalCenter

                        percent: root.powerManager.batteryPercentage
                        charging: root.powerManager.batteryStatus === "Charging"
                        lowPower: root.powerManager.activeMode === "eco"
                        showPercent: false

                        tintColor: root.settings.popupColors.power.text
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter

                        spacing: 1

                        Text {
                            textFormat: Text.PlainText
                            text:
                                root.powerManager.batteryPercentage >= 0
                                ? root.powerManager.batteryPercentage + "%"
                                : "--"

                            color: root.settings.popupColors.power.text

                            font.family: root.settings.fontFamily
                            font.pixelSize: 25
                            font.weight: Font.Medium
                        }

                        Text {
                            textFormat: Text.PlainText
                            text: root.powerManager.batteryStatus

                            color: root.settings.popupColors.power.secondaryText

                            font.family: root.settings.fontFamily
                            font.pixelSize: 10
                        }
                    }
                }

                // BATTERY PROGRESS

                Rectangle {
                    id: batteryTrack

                    width: parent.width
                    height: 6

                    radius: root.settings.capsuleRadius(width, height)

                    color:
                        root.settings.popupColors.power.progressTrack

                    Rectangle {
                        width:
                            batteryTrack.width
                            * root.batteryProgress

                        height: parent.height

                        radius: root.settings.capsuleRadius(width, height)

                        color: root.settings.popupColors.power.accent
                    }
                }

                // ESTIMATED TIME

                Item {
                    width: parent.width
                    height: 15

                    Text {
                        textFormat: Text.PlainText
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        text: "Time"

                        color: root.settings.popupColors.power.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        text: root.powerManager.batteryTimeText

                        color: root.settings.popupColors.power.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                    }
                }

                // POWER RATE

                Item {
                    width: parent.width
                    height: 15

                    Text {
                        textFormat: Text.PlainText
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        text: "Power rate"

                        color: root.settings.popupColors.power.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        text: root.powerManager.batteryRateText

                        color: root.settings.popupColors.power.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                    }
                }

                // DIVIDER

                Rectangle {
                    width: parent.width
                    height: 1

                    color: root.settings.popupColors.power.progressTrack
                }

                // BATTERY HEALTH

                Item {
                    width: parent.width
                    height: 15

                    Text {
                        textFormat: Text.PlainText
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        text: "Battery health"

                        color: root.settings.popupColors.power.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        text: root.powerManager.batteryHealthText

                        color: root.settings.popupColors.power.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                    }
                }

                // ENERGY

                Item {
                    width: parent.width
                    height: 15

                    Text {
                        textFormat: Text.PlainText
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        text: "Energy"

                        color: root.settings.popupColors.power.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        text: root.powerManager.batteryEnergyText

                        color: root.settings.popupColors.power.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                    }
                }
            }
        }
    }
    }
}