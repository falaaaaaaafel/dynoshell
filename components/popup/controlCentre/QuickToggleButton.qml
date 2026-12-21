
import QtQuick
import "../../animations"
import "../../layout"

Item {
    id: root

    required property var settings

    required property string iconName
    // Drawn while the toggle is off, when the icon has an off variant.
    property string offIconName: ""
    required property string accessibleName

    property bool active: false
    property bool busy: false
    property int countdown: 0

    // Why the toggle cannot be used (a required program is missing); "" = usable.
    property string note: ""

    signal activated()
    signal contextRequested()

    implicitHeight:
        settings.controlCentreQuickToggleHeight

    implicitWidth: 64

    // Accessible name without visible text.
    Accessible.name: root.accessibleName
    Accessible.description: root.note

    readonly property color currentSurfaceColor:
        active
        ? settings.popupColors.controlCentre.accent
        : pointerHover.hovered
            ? settings.popupColors.common.hover
            : settings.popupColors.controlCentre.elevated

    readonly property color currentIconColor:
        active
        ? settings.popupColors.common.textOnAccent
        : settings.popupColors.controlCentre.text

    // =================================
    // TILE SURFACE
    // =================================

    Rectangle {
        id: tileSurface

        anchors.centerIn: parent

        width: Math.min(root.width, root.height)
        height : width

        radius: width / 2

        color: root.currentSurfaceColor

        antialiasing: true

        opacity:
            root.note !== ""
            ? 0.35
            : root.busy
              ? 0.65
              : 1

        // ---------------------------------
        // ICON ONLY
        // ---------------------------------

        SwapIcon {
            anchors.centerIn: parent

            settings: root.settings

            width:
                root.settings.controlCentreQuickToggleIconSize

            height: width

            icon:
                root.settings.controlCentreAssetIconSource(
                    root.active || root.offIconName === ""
                    ? root.iconName
                    : root.offIconName
                )

            tintColor: root.currentIconColor

            fillMode: Image.PreserveAspectFit
            visible: root.countdown <= 0
        }

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent

            visible: root.countdown > 0

            text: String(root.countdown)

            color: root.currentIconColor

            font.family: root.settings.fontFamily
            font.pixelSize:
                root.settings.controlCentreQuickToggleIconSize

            font.weight: Font.Bold
        }

        // ---------------------------------
        // INTERACTION
        // ---------------------------------

        HoverHandler {
            id: pointerHover

            enabled: root.enabled && !root.busy

            blocking: false

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: pointerTap

            enabled:
                root.enabled
                && !root.busy

            acceptedButtons: Qt.LeftButton

            onTapped:
                root.activated()
        }

        TapHandler {
            id: pointerContextTap

            enabled:
                root.enabled
                && !root.busy

            acceptedButtons: Qt.RightButton

            onTapped:
                root.contextRequested()
        }

        // ---------------------------------
        // COLOR MOTION
        // ---------------------------------

        Behavior on color {
            enabled:
                root.settings.motion.global.motionEnabled
                && root.settings.motion.controlCentre.enabled

            IslandColorAnimation {
                settings: root.settings
                channel: "control-centre-color"
            }
        }
    }
}
