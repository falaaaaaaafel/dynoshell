import QtQuick
import "../animations"
import "../theme"

// The workspaces as their own small pill, left of the resting island: the
// focused one as its number in a capsule, the others as dots. A click
// switches workspace. Shown with two or more workspaces; it fades out while
// the pill module is open (the module has no workspace list of its own).
Item {
    id: root

    required property var settings
    required property bool moduleOpen
    required property bool systemTrayReady

    // WorkspaceManager.items / shown.
    property var items: []
    property bool shown: false

    signal workspaceRequested(int workspaceId)

    readonly property bool hasWorkspaces: root.shown && root.items.length >= 2
    readonly property bool pointerHovered: hover.hovered
    readonly property alias indicator: indicator

    readonly property real horizontalPadding: Math.round(root.height * 0.2)

    width: indicator.row.implicitWidth + root.horizontalPadding * 2
    height: root.settings.systemTrayHeight

    opacity: root.hasWorkspaces && root.systemTrayReady && !root.moduleOpen ? 1 : 0

    // Kept while its fade-out runs.
    visible: root.hasWorkspaces || opacity > 0.001

    enabled: root.hasWorkspaces && root.systemTrayReady && !root.moduleOpen

    z: 4

    GlobalShadow {
        anchors.fill: surface
        z: -1

        shadowSettings: root.settings.shadowSettings
        cornerRadius: surface.radius
    }

    Rectangle {
        id: surface

        anchors.fill: parent

        radius: root.settings.capsuleRadius(width, height)
        color: root.settings.idleColors.surfaceColor

        border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0
        border.color: root.settings.idleColors.outlineColor
    }

    WorkspaceIndicator {
        id: indicator

        anchors.centerIn: parent

        settings: root.settings
        items: root.items
        shown: root.hasWorkspaces
        rowHeight: root.height

        onWorkspaceRequested: workspaceId => root.workspaceRequested(workspaceId)
    }

    HoverHandler {
        id: hover

        enabled: root.enabled
        blocking: false
    }

    Behavior on width {
        enabled: root.settings.motion.global.motionEnabled

        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }

    Behavior on opacity {
        enabled: root.settings.motion.global.motionEnabled

        IslandTransitionAnimation {
            settings: root.settings
            channel: "pill"
            durationOverride: root.settings.systemTrayFadeDuration
        }
    }
}
