import QtQuick

// The Island while an app fills the screen: it is away, and comes down from the
// top edge over the app when something of it is opened or the pointer is pushed
// against that edge. The app stays as it is.
QtObject {
    id: root

    // An app fills the screen that has the bar.
    property bool wanted: false
    // A popup, the module row or a menu is open, or still closing.
    property bool open: false
    property bool hovered: false
    property bool animate: true

    // Follows `wanted`, but never while something is open.
    property bool covered: false
    // Called by the pointer at the edge of the screen.
    property bool edge: false
    readonly property bool summoned: root.covered && (root.open || root.edge)

    // The bar is above the app: from the call until it is away again.
    property bool over: false
    readonly property bool away: root.covered && !root.over

    // 0 away, 1 in its place. It jumps with `covered`, unseen.
    property bool jump: false
    property real reveal: !root.covered || root.summoned ? 1 : 0

    // Before and after `covered` changes, for what has to change with it.
    signal switched()

    Behavior on reveal {
        enabled: root.animate && !root.jump
        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
    }

    function follow() {
        if (root.covered === root.wanted || root.open)
            return

        root.jump = true
        root.edge = false
        root.over = false
        root.covered = root.wanted
        root.switched()
        root.jump = false
    }

    // The pointer is at the edge.
    function call() {
        if (!root.covered)
            return

        root.edge = true
        letGo.restart()
    }

    onWantedChanged: root.follow()
    onOpenChanged: {
        root.follow()
        if (!root.open && root.edge)
            letGo.restart()
    }
    onHoveredChanged: if (!root.hovered) letGo.restart()
    onSummonedChanged: if (root.summoned) root.over = true
    onRevealChanged: if (root.reveal <= 0) root.over = false

    // Nobody is there any more.
    readonly property var letGo: Timer {
        id: letGo
        interval: 600
        onTriggered: if (!root.hovered && !root.open) root.edge = false
    }
}
