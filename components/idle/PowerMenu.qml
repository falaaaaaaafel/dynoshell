import QtQuick

import "../layout"
import "../theme"
import "../data/PowerRules.js" as PowerRules
import "../data/WindowModes.js" as WindowModes

// The popup of a right click on the resting Island: the state of the battery,
// the power mode, and when Eco, Power saver and Gaming come on by themselves.
// It stands right of the Island in the Island's own colour. Everything here is
// also in Settings > Power and Settings > Windows, and changes the same values.
Item {
    id: root

    required property var settings
    // PowerManager.
    required property var powerManager
    // InputOptionsManager: it keeps when the window modes come on, and knows
    // WindowModeManager. Null without them.
    property var windowOptions: null
    // The stored preferences (Auto Eco), or null.
    property var preferences: null

    property bool open: false

    // Choosing the level for "Eco below", in place of the three lines.
    property bool choosingLevel: false

    signal settingsRequested()

    function show() {
        root.choosingLevel = false
        root.open = true
    }

    function close() {
        root.open = false
    }

    // =================================
    // STATE
    // =================================

    readonly property bool hasBattery: root.powerManager !== null && root.powerManager.batteryAvailable === true
    readonly property string mode: root.powerManager ? root.powerManager.activeMode : "unknown"
    readonly property bool modeAvailable: root.mode === "lite" || root.mode === "eco" || root.mode === "max"

    readonly property bool ecoOnBattery: root.preferences !== null && root.preferences.powerSaverOnBattery === true
    readonly property int ecoBelow: root.preferences !== null ? root.preferences.powerSaverBelow : 0

    readonly property var windowModes: root.windowOptions !== null && root.windowOptions.values.modes || ({})
    readonly property var modeManager: root.windowOptions !== null ? root.windowOptions.modeManager : null

    function modePart(id, key) {
        return WindowModes.shown(root.windowModes, id)[key]
    }

    function toggleModePart(id, key) {
        root.windowOptions.setBlock("modes", WindowModes.withPart(root.windowModes, id, key, !root.modePart(id, key)))
    }

    readonly property string title: root.hasBattery ? root.powerManager.batteryStatus : "Power"
    // Several texts in one, longest first: Text shows the first that fits.
    readonly property string line: !root.hasBattery ? "No battery" : PowerRules.batteryLines({
        status: root.powerManager.batteryStatus,
        chargeMode: root.powerManager.chargeMode,
        time: root.powerManager.batteryTimeText,
        rate: root.powerManager.batteryRateText,
        health: root.powerManager.batteryHealthText
    }).join("\u009c")

    // =================================
    // LOOK
    // =================================

    readonly property var colors: root.settings.islandColors.common
    readonly property color ink: root.colors.text
    readonly property color faintInk: root.colors.secondaryText

    // Cards and buttons that are off are the text colour over the surface, so
    // they are neutral on black, on white and on glass. Only what is on takes
    // the accent.
    readonly property color cardColor: Qt.alpha(root.ink, root.settings.isDarkAppearance ? 0.10 : 0.06)
    readonly property color offColor: Qt.alpha(root.ink, root.settings.isDarkAppearance ? 0.13 : 0.09)

    readonly property real padding: 10
    readonly property real cardRadius: 16
    readonly property real lineHeight: 38

    readonly property bool animated: root.settings.motion.global.motionEnabled

    width: root.settings.textSize(300)
    height: body.item ? body.item.implicitHeight : 0

    visible: opacity > 0.01
    enabled: root.open
    opacity: root.open ? 1 : 0

    Behavior on opacity {
        enabled: root.animated
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    component Words: Text {
        textFormat: Text.PlainText
        color: root.ink
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(12)
        font.weight: root.settings.mediumFontWeight
        font.features: { "tnum": 1 }
    }

    // What a button shows under the pointer.
    component Light: SmoothRectangle {
        property bool hovered: false
        property bool pressed: false

        anchors.fill: parent
        smoothness: root.settings.cornerSmoothness
        color: root.ink
        opacity: pressed ? 0.16 : hovered ? 0.08 : 0

        Behavior on opacity {
            enabled: root.animated
            NumberAnimation { duration: 120 }
        }
    }

    // A round button of a line: on in the accent colour, off in grey.
    component Chip: Rectangle {
        id: chip

        property string text: ""
        property bool on: false
        // It opens a choice.
        property bool more: false
        // What it says to a screen reader, with the line it belongs to.
        property string words: chip.text

        signal clicked()

        width: chipText.implicitWidth + 20 + (chip.more ? 11 : 0)
        height: 26
        radius: height / 2
        color: chip.on ? root.colors.accent : root.offColor

        Accessible.role: Accessible.Button
        Accessible.name: chip.words
        Accessible.checkable: !chip.more
        Accessible.checked: chip.on
        Accessible.onPressAction: chip.clicked()

        Behavior on color {
            enabled: root.animated
            ColorAnimation { duration: 140 }
        }

        Light {
            radius: chip.radius
            hovered: chipHover.hovered
            pressed: chipTap.pressed
        }

        Words {
            id: chipText

            x: (chip.width - (chip.more ? 11 : 0) - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: chip.text
            color: chip.on ? root.colors.textOnAccent : root.ink
            font.pixelSize: root.settings.textSize(11)
        }

        AdaptiveIcon {
            visible: chip.more
            anchors.right: parent.right
            anchors.rightMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            width: 11
            height: 11
            settings: root.settings
            source: root.settings.settingsIconSource("chevron-down")
            tintColor: chip.on ? root.colors.textOnAccent : root.faintInk
        }

        HoverHandler {
            id: chipHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: chipTap

            onTapped: chip.clicked()
        }
    }

    // An icon, a name and its buttons. The icon lights up while it counts.
    component Line: Item {
        id: line

        property string icon: ""
        property string text: ""
        property bool active: false
        default property alias chips: chipRow.data

        width: parent.width
        height: root.lineHeight

        AdaptiveIcon {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            settings: root.settings
            source: root.settings.settingsIconSource(line.icon)
            tintColor: line.active ? root.colors.accent : root.ink
        }

        Words {
            x: 38
            width: chipRow.x - x - 6
            anchors.verticalCenter: parent.verticalCenter
            text: line.text
            elide: Text.ElideRight
        }

        Row {
            id: chipRow

            anchors.right: parent.right
            anchors.rightMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
        }
    }

    component Card: SmoothRectangle {
        width: parent.width
        radius: root.cardRadius
        smoothness: root.settings.cornerSmoothness
        color: root.cardColor
    }

    // Built when the popup opens and dropped when it has faded out: some hundred
    // items that move with the Island cost its animations a frame, also unseen.
    Loader {
        id: body

        anchors.fill: parent
        active: root.visible || root.open
        sourceComponent: content
    }

    Component {
        id: content

        // Grows into place. Not the popup itself: the window takes clicks where
        // that is, and would keep the size from the start of the animation.
        Item {
            id: face

            // From the first frame on, then it is open.
            property bool shown: false
            Component.onCompleted: face.shown = true

            implicitHeight: column.implicitHeight + root.padding * 2

            scale: face.shown && root.open ? 1 : 0.96
            transformOrigin: Item.TopLeft

            Behavior on scale {
                enabled: root.animated
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            ShellSurface {
                anchors.fill: parent

                settings: root.settings
                solid: root.settings.idleColors.surfaceColor

                radius: root.cardRadius + root.padding
                border.color: root.settings.idleColors.outlineColor
            }

            // Keeps clicks beside a button from reaching what is under the popup.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            Column {
                id: column

                x: root.padding
                y: root.padding
                width: root.width - root.padding * 2
                spacing: 8

                // ---------------------------------
                // BATTERY, AND THE WAY TO SETTINGS
                // ---------------------------------

                Item {
                    width: parent.width
                    height: Math.max(36, words.implicitHeight)

                    Column {
                        id: words

                        x: 6
                        width: gear.x - x - 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Words {
                            objectName: "powerMenuTitle"
                            width: parent.width
                            text: root.title
                            elide: Text.ElideRight
                            font.pixelSize: root.settings.textSize(14)
                            font.weight: Font.DemiBold
                        }

                        Words {
                            objectName: "powerMenuLine"
                            visible: text !== ""
                            width: parent.width
                            text: root.line
                            elide: Text.ElideRight
                            color: root.faintInk
                            font.pixelSize: root.settings.textSize(11)
                            font.weight: root.settings.normalFontWeight
                        }
                    }

                    Rectangle {
                        id: gear

                        objectName: "powerMenuSettings"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        radius: 14
                        color: root.cardColor

                        Accessible.role: Accessible.Button
                        Accessible.name: "Power settings"
                        Accessible.onPressAction: root.settingsRequested()

                        Light {
                            radius: gear.radius
                            hovered: gearHover.hovered
                            pressed: gearTap.pressed
                        }

                        AdaptiveIcon {
                            anchors.centerIn: parent
                            width: 15
                            height: 15
                            settings: root.settings
                            source: root.settings.iconUrl("settings")
                            tintColor: root.ink
                        }

                        HoverHandler {
                            id: gearHover

                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            id: gearTap

                            onTapped: root.settingsRequested()
                        }
                    }
                }

                // ---------------------------------
                // POWER MODE
                // ---------------------------------

                Card {
                    height: 40

                    Row {
                        x: 4
                        y: 4

                        Repeater {
                            model: [{ id: "lite", label: "Lite", about: "Balanced" }, { id: "eco", label: "Eco", about: "Power saver" }, { id: "max", label: "Max", about: "Performance" }]

                            SmoothRectangle {
                                id: segment

                                required property var modelData
                                readonly property bool on: root.mode === segment.modelData.id
                                readonly property bool possible: root.modeAvailable && (segment.modelData.id !== "max" || root.powerManager.maxModeAvailable === true)

                                function pick() {
                                    if (segment.possible)
                                        root.powerManager.setMode(segment.modelData.id)
                                }

                                objectName: "powerMenuMode-" + segment.modelData.id
                                width: (column.width - 8) / 3
                                height: 32
                                radius: root.cardRadius - 4
                                smoothness: root.settings.cornerSmoothness
                                color: segment.on ? root.colors.accent : Qt.alpha(root.colors.accent, 0)
                                opacity: segment.possible ? 1 : 0.4

                                Accessible.role: Accessible.RadioButton
                                Accessible.name: segment.modelData.label + ", " + segment.modelData.about
                                Accessible.checked: segment.on
                                Accessible.onPressAction: segment.pick()

                                Behavior on color {
                                    enabled: root.animated
                                    ColorAnimation { duration: 140 }
                                }

                                Light {
                                    radius: segment.radius
                                    hovered: segment.possible && segmentHover.hovered
                                    pressed: segment.possible && segmentTap.pressed
                                }

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    AdaptiveIcon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 15
                                        height: 15
                                        settings: root.settings
                                        source: root.settings.powerModeIconSource(segment.modelData.id)
                                        tintColor: segment.on ? root.colors.textOnAccent : root.ink
                                    }

                                    Words {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: segment.modelData.label
                                        color: segment.on ? root.colors.textOnAccent : root.ink
                                    }
                                }

                                HoverHandler {
                                    id: segmentHover

                                    cursorShape: segment.possible ? Qt.PointingHandCursor : Qt.ArrowCursor
                                }

                                TapHandler {
                                    id: segmentTap

                                    onTapped: segment.pick()
                                }
                            }
                        }
                    }
                }

                // ---------------------------------
                // WHAT COMES ON BY ITSELF
                // ---------------------------------

                Card {
                    height: (root.choosingLevel ? levels : lines).implicitHeight + 6

                    Column {
                        id: lines

                        y: 3
                        width: parent.width
                        visible: !root.choosingLevel

                        Line {
                            visible: root.hasBattery && root.modeAvailable && root.preferences !== null
                            icon: "leaf"
                            text: "Auto Eco"

                            Chip {
                                objectName: "powerMenuEcoOnBattery"
                                text: "On battery"
                                words: "Eco on battery"
                                on: root.ecoOnBattery
                                onClicked: root.preferences.powerSaverOnBattery = !root.ecoOnBattery
                            }

                            Chip {
                                objectName: "powerMenuEcoBelow"
                                text: root.ecoBelow > 0 ? "Below " + root.ecoBelow + "%" : "Below\u2026"
                                words: root.ecoBelow > 0 ? "Eco below " + root.ecoBelow + " %" : "Eco below a level: never"
                                on: root.ecoBelow > 0
                                more: true
                                onClicked: root.choosingLevel = true
                            }
                        }

                        Line {
                            visible: root.modeManager !== null
                            icon: "animation"
                            text: "Power saver"
                            active: root.modeManager !== null && root.modeManager.reason("saver") !== ""

                            Chip {
                                objectName: "powerMenuSaverNow"
                                text: "Now"
                                words: "Power saver now"
                                on: root.modeManager !== null && root.modeManager.forced.saver === true
                                onClicked: root.modeManager.toggle("saver")
                            }

                            Chip {
                                objectName: "powerMenuSaverWithEco"
                                text: "With Eco"
                                words: "Power saver with Eco"
                                on: root.modePart("saver", "profile")
                                onClicked: root.toggleModePart("saver", "profile")
                            }
                        }

                        Line {
                            visible: root.modeManager !== null
                            icon: "play"
                            text: "Gaming"
                            active: root.modeManager !== null && root.modeManager.reason("gaming") !== ""

                            Chip {
                                objectName: "powerMenuGamingNow"
                                text: "Now"
                                words: "Gaming now"
                                on: root.modeManager !== null && root.modeManager.forced.gaming === true
                                onClicked: root.modeManager.toggle("gaming")
                            }

                            Chip {
                                objectName: "powerMenuGamingFullscreen"
                                text: "In fullscreen"
                                words: "Gaming while an app is fullscreen"
                                on: root.modePart("gaming", "auto")
                                onClicked: root.toggleModePart("gaming", "auto")
                            }
                        }
                    }

                    // As high as the three lines, so the popup keeps its size.
                    Column {
                        id: levels

                        y: 3
                        width: parent.width
                        visible: root.choosingLevel

                        Item {
                            id: backLine

                            objectName: "powerMenuBack"
                            width: parent.width
                            height: root.lineHeight

                            Accessible.role: Accessible.Button
                            Accessible.name: "Back"
                            Accessible.onPressAction: root.choosingLevel = false

                            AdaptiveIcon {
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                rotation: 90
                                settings: root.settings
                                source: root.settings.settingsIconSource("chevron-down")
                                tintColor: root.ink
                            }

                            Words {
                                x: 38
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Eco below"
                            }

                            HoverHandler {
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped: root.choosingLevel = false
                            }
                        }

                        Grid {
                            id: levelGrid

                            x: 7
                            columns: 4
                            columnSpacing: 5
                            rowSpacing: 0

                            Repeater {
                                model: PowerRules.SAVER_LEVELS

                                Item {
                                    id: level

                                    required property int modelData

                                    width: (levels.width - levelGrid.x * 2 - levelGrid.columnSpacing * 3) / 4
                                    height: root.lineHeight

                                    Chip {
                                        objectName: "powerMenuLevel-" + level.modelData
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width
                                        text: level.modelData === 0 ? "Never" : level.modelData + "%"
                                        words: level.modelData === 0 ? "Never" : "Eco below " + level.modelData + " %"
                                        on: root.ecoBelow === level.modelData
                                        onClicked: {
                                            root.preferences.powerSaverBelow = level.modelData
                                            root.choosingLevel = false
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
}
