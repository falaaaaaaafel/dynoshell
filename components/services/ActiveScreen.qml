import QtQuick
import Quickshell
import Quickshell.Hyprland

// The screen DynoShell is on: the one that has Hyprland's focus. Hyprland says
// when that changes, nothing is polled. Moving the window of the bar takes
// several frames, so nobody waits for it: `next` changes with the focus, and
// pictures of the bar (BarStrips) stand in on both screens until the real one
// has arrived.
QtObject {
    id: root

    // Something is open that would be cut off (a popup, the lock screen): stay.
    property bool held: false

    // Milliseconds: until the window goes (it does not follow a pointer that
    // only crosses), until it is surely drawn over there, and how long picture
    // and bar are both there then, so that no frame has neither.
    property int leaveDelay: 15
    property int arriveDelay: 120
    property int overlap: 30

    readonly property var screens: Quickshell.screens
    readonly property bool several: root.screens.length > 1
    readonly property string wanted: Hyprland.focusedMonitor ? String(Hyprland.focusedMonitor.name) : ""

    property string next: ""
    property string name: ""

    // The pictures stand in for the bar.
    property bool travelling: false
    // The bar itself is not to be seen.
    property bool hidden: false

    readonly property var screen: root.find(root.name) || root.screens[0] || null

    function find(name) {
        return root.screens.find(screen => screen.name === name) || null
    }

    function look() {
        if (root.find(root.wanted) === null)
            return

        if (root.find(root.name) === null) {
            root.next = root.wanted // the first one, or its screen is gone
            root.finish()
            return
        }

        if (root.held) {
            // Opened on the way: it belongs where the focus went.
            if (root.travelling)
                root.finish()
            return
        }

        if (root.wanted === root.next)
            return

        root.travelling = true
        root.next = root.wanted
        arrive.stop()
        // In the same frame: the bar shows the windows of the other screen next.
        root.hidden = true
        leave.restart()
    }

    // At its place, without pictures.
    function finish() {
        leave.stop()
        arrive.stop()
        root.name = root.next
        root.hidden = false
        root.travelling = false
    }

    onWantedChanged: root.look()
    onHeldChanged: root.look()
    onScreensChanged: root.look()
    Component.onCompleted: root.look()

    readonly property var leave: Timer {
        id: leave
        interval: root.leaveDelay
        onTriggered: {
            root.name = root.next
            arrive.restart()
        }
    }

    readonly property var arrive: Timer {
        id: arrive
        interval: root.arriveDelay
        onTriggered: {
            root.hidden = false
            settle.restart()
        }
    }

    readonly property var settle: Timer {
        id: settle
        interval: root.overlap
        onTriggered: if (!root.hidden && !leave.running) root.travelling = false
    }
}
