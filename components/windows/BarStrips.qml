import QtQuick
import QtQuick.Effects
import QtQml
import Quickshell
import Quickshell.Wayland

// The room that windows leave free at the top, on every screen, and in it on
// the screens without the focus a blurred picture of the bar. There is only one
// real bar (ActiveScreen): a second one would cost as much memory again. The
// picture is taken when the bar has come to rest and once a minute for the
// clock; between that nothing is drawn.
Item {
    id: root

    required property var settings
    required property var island

    // The screen that has the bar, or gets it now.
    property string activeName: ""
    property var screens: Quickshell.screens

    // Nothing is open or shown for a moment: the bar looks as it mostly does.
    property bool resting: true

    // The window with the bar is there: without it no picture can be taken.
    property bool drawn: true
    onDrawnChanged: if (root.drawn) soon.restart()

    // The lock screen copies the screens: the pictures would stay in that as a
    // smudge.
    property bool concealed: false
    readonly property bool showing: root.several && root.picture !== null && !root.concealed

    readonly property bool several: root.screens.length > 1

    // Turns an item into a picture. Tests replace it.
    property var grabber: (item, size, done) => item.grabToImage(done, size)

    // The last picture (kept, or its address stops working) and its place in
    // the window: x from the middle, y from the top.
    property var picture: null
    property rect place: Qt.rect(0, 0, 0, 0)
    readonly property int margin: 20

    width: 0
    height: 0
    clip: true

    function stripAt(index) {
        return strips.objectAt(index)
    }

    // =================================
    // THE PICTURE
    // =================================

    function refresh() {
        if (!root.several || !root.resting || !root.drawn)
            return

        const covered = root.island.coveredArea()

        if (covered.w <= 0 || covered.h <= 0)
            return

        const at = root.island.mapToItem(null, 0, 0)
        const x = Math.floor(covered.x) - root.margin
        const y = Math.max(0, Math.floor(covered.y) - root.margin)
        const w = Math.ceil(covered.w) + root.margin * 2
        const h = Math.ceil(covered.y + covered.h) + root.margin - y
        const middle = at.x + root.island.width / 2

        shot.sourceRect = Qt.rect(x - at.x, y - at.y, w, h)
        shot.width = w
        shot.height = h
        shot.scheduleUpdate()

        root.grabber(shot, Qt.size(w, h), result => {
            if (!result || !result.url || !root.resting)
                return

            root.place = Qt.rect(x - middle, y, w, h)
            root.picture = result
        })
    }

    onRestingChanged: if (root.resting) soon.restart()
    onActiveNameChanged: soon.restart()
    onSeveralChanged: {
        root.picture = null
        soon.restart()
    }
    Component.onCompleted: soon.restart()

    // Once what moves has settled.
    Timer {
        id: soon
        interval: 700
        onTriggered: root.refresh()
    }

    // Just after each full minute.
    Timer {
        id: minute
        running: root.several
        interval: 60000
        onRunningChanged: if (running) interval = 60500 - Date.now() % 60000
        onTriggered: {
            root.refresh()
            interval = 60500 - Date.now() % 60000
            restart()
        }
    }

    ShaderEffectSource {
        id: shot
        sourceItem: root.several ? root.island : null
        live: false
        visible: root.several
    }

    // =================================
    // ONE STRIP PER SCREEN
    // =================================

    Instantiator {
        id: strips

        model: root.screens

        delegate: PanelWindow {
            id: strip

            required property var modelData

            readonly property bool away: root.several && root.activeName !== "" && modelData.name !== root.activeName
            readonly property alias still: still

            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            // Never changes when a popup opens or closes.
            implicitHeight: Math.max(root.settings.idleReservedTopHeight, root.several ? root.place.y + root.place.height + root.margin : 0)
            exclusiveZone: root.settings.idleReservedTopHeight
            exclusionMode: ExclusionMode.Normal

            color: "transparent"
            surfaceFormat.opaque: false

            WlrLayershell.layer: WlrLayer.Top
            // Not among the layers that get liquid glass: the soft edge would show it.
            WlrLayershell.namespace: "dynoshell-strip"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            // Completely click-through.
            mask: Region {
                item: null
            }

            Item {
                id: still

                // 0 as sharp as the bar, 1 blurred.
                property real amount: strip.away ? 1 : 0

                Behavior on amount {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                x: Math.round(parent.width / 2 + root.place.x)
                y: root.place.y
                width: root.place.width
                height: root.place.height

                visible: root.showing && (strip.away || still.amount > 0.01)
                opacity: 1 - 0.2 * still.amount

                Image {
                    id: image
                    anchors.fill: parent
                    source: root.picture !== null ? root.picture.url : ""
                    cache: false
                    visible: false
                }

                MultiEffect {
                    anchors.fill: parent
                    source: image
                    blurEnabled: true
                    blurMax: 20
                    blur: still.amount
                }
            }
        }
    }
}
