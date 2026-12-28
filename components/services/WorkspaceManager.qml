import QtQuick
import Quickshell.Hyprland
import "../data/Workspaces.js" as Workspaces

// Hyprland workspaces for the pill module and the workspace badge.
//
// Everything comes from Quickshell's Hyprland connection, which follows
// Hyprland's own events (no polling): the workspaces, the windows on each one
// and the focused workspace. `items` lists the workspaces that hold a window;
// `badge` holds the number of the workspace just switched to for a moment, so
// the island can turn into a circle that shows it.
QtObject {
    id: root

    // How long the badge stays after a switch (milliseconds). The Island needs
    // 200 more to turn back: the whole takes 0.6 s.
    property int badgeDuration: 400

    readonly property var workspaces: Hyprland.workspaces ? Hyprland.workspaces.values : []
    readonly property var focused: Hyprland.focusedWorkspace
    readonly property int focusedId: root.focused ? root.focused.id : 0

    readonly property var items: Workspaces.visibleWorkspaces(
        root.workspaces.map(w => ({
            id: w.id,
            name: w.name,
            windows: w.toplevels ? w.toplevels.values.length : 0
        })),
        root.focusedId)

    readonly property bool shown: Workspaces.shouldShow(root.items)

    // The number shown in the island for a moment after a switch, or "".
    property string badge: ""

    // The focused workspace before the last change (0 until the first one).
    property int previousId: 0
    property bool armed: false

    // Screen name -> the workspace last seen on it, and the screen before. Going
    // to another screen is no switch: what it shows was there already.
    property var lastOn: ({})
    property string previousScreen: ""

    function screenOf(workspace) {
        return workspace && workspace.monitor ? String(workspace.monitor.name) : ""
    }

    // Notes the place, and says whether only the screen has changed.
    function onlyScreenChanged() {
        const screen = root.screenOf(root.focused)
        const known = screen !== root.previousScreen && (root.lastOn[screen] === undefined || root.lastOn[screen] === root.focusedId)
        const moved = known && root.previousScreen !== "" && screen !== ""

        if (screen !== "") {
            root.previousScreen = screen
            root.lastOn[screen] = root.focusedId
        }

        return moved
    }

    onFocusedIdChanged: {
        const next = root.onlyScreenChanged() ? "" : root.badgeText()
        root.previousId = root.focusedId

        if (next === "")
            return

        root.badge = next
        badgeTimer.restart()
    }

    function badgeText() {
        if (!root.armed)
            return ""

        return Workspaces.badgeFor(root.previousId, root.focusedId, root.focused ? root.focused.name : "")
    }

    // Switches to a workspace shown in the indicator.
    function activate(id) {
        const target = root.workspaces.find(w => w.id === id)

        if (!target)
            return false

        target.activate()
        return true
    }

    readonly property var badgeTimer: Timer {
        interval: root.badgeDuration
        repeat: false

        onTriggered: root.badge = ""
    }

    // The first reading at start is not a switch.
    Component.onCompleted: {
        root.previousId = root.focusedId
        root.onlyScreenChanged()
        root.armed = true
    }
}
