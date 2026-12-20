pragma Singleton
import QtQuick

// Stub of the Quickshell.Hyprland singleton: tests emit raw events by hand
// and set the workspaces (objects with id, name, toplevels.values, activate()).
QtObject {
    signal rawEvent(var event)

    property var workspaces: ({ values: [] })
    property var focusedWorkspace: null

    property var dispatched: []
    function dispatch(request) { dispatched = dispatched.concat([request]) }
}
