import QtQuick
import Quickshell
import Quickshell.Hyprland

// The screen DynoShell is on: the one that has Hyprland's focus. Hyprland says
// when that changes, nothing is polled. `next` goes ahead of `screen` by a
// moment, so that the picture that stays behind (BarStrips) is drawn before the
// real bar leaves, and is there without a gap.
QtObject {
    id: root

    // Something is open that would be cut off (a popup, the lock screen): stay.
    property bool held: false

    // How long the pointer has to be on the other screen, and the head start of
    // the picture (milliseconds).
    property int settleDelay: 60
    property int headStart: 50

    readonly property var screens: Quickshell.screens
    readonly property bool several: root.screens.length > 1
    readonly property string wanted: Hyprland.focusedMonitor ? String(Hyprland.focusedMonitor.name) : ""

    property string next: ""
    property string name: ""

    readonly property var screen: root.find(root.name) || root.screens[0] || null

    function find(name) {
        return root.screens.find(screen => screen.name === name) || null
    }

    function look() {
        if (root.find(root.wanted) === null || root.wanted === root.name)
            settle.stop()
        else if (root.find(root.name) === null)
            root.go() // the first one, or its screen is gone: at once
        else if (!root.held)
            settle.restart()
        else
            settle.stop()
    }

    function go() {
        root.next = root.wanted

        if (root.find(root.name) === null)
            root.name = root.next
        else
            leave.restart()
    }

    onWantedChanged: root.look()
    onHeldChanged: root.look()
    onScreensChanged: root.look()
    Component.onCompleted: root.look()

    readonly property var settle: Timer {
        id: settle
        interval: root.settleDelay
        onTriggered: root.go()
    }

    readonly property var leave: Timer {
        id: leave
        interval: root.headStart
        onTriggered: {
            root.name = root.next
            root.look() // the focus has moved on meanwhile
        }
    }
}
