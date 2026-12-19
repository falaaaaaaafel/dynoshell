import QtQuick
import Quickshell
import Quickshell.Wayland

// One lock surface per screen (created by LockScreenManager's WlSessionLock).
// Behind the blur lies a still copy of this screen, taken while the lock
// starts: the compositor still draws the desktop until every lock surface is
// shown, and refuses copies once it is locked.
WlSessionLockSurface {
    id: root

    required property var settings
    required property var manager

    property var mediaManager: null
    property var powerManager: null
    property var connectivityManager: null

    // See-through until the content draws: the first frame then shows the
    // desktop the compositor still draws (or its own black once locked), not
    // a dark frame before the copy of the desktop arrives. Quickshell advises
    // a transparent surface with coloured content, as done here.
    color: "transparent"

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // For tests.
    readonly property alias content: content

    LockScreenContent {
        id: content

        anchors.fill: parent

        settings: root.settings
        manager: root.manager
        mediaManager: root.mediaManager
        powerManager: root.powerManager
        connectivityManager: root.connectivityManager

        now: clock.date

        showIsland:
            root.screen !== null
            && root.manager.islandScreenName !== ""
            && root.screen.name === root.manager.islandScreenName

        backdrop: Component {
            ScreencopyView {
                captureSource: root.screen
                live: false
                paintCursor: false
            }
        }
    }
}
