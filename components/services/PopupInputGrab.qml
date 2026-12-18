import QtQuick
import Quickshell.Hyprland

// While a popup is open, DynoShell takes over pointer and keyboard input
// (hyprland_focus_grab_v1): applications get neither clicks nor keys, and the
// first click anywhere outside DynoShell's windows ends the grab, gives input
// back to the application that was active and asks the shell to close its
// popups. Hyprland consumes that click (the application never sees it).
QtObject {
    id: root

    // The windows that keep receiving input (the panel and the overlays).
    property var windows: []

    // True while any popup is open.
    property bool wanted: false

    // The compositor ended the grab (a click or touch outside).
    signal dismissed()

    property var grab: HyprlandFocusGrab {
        windows: root.windows
        active: root.wanted

        onCleared: {
            // A clear that arrives after the popups closed themselves is ours.
            if (root.wanted)
                root.dismissed()
        }
    }
}
