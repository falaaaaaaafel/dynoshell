import QtQuick
import QtQuick.Effects
import QtQml
import Quickshell
import Quickshell.Wayland

// The room that windows leave free at the top, on every screen, and in it on
// the screens without the focus a blurred picture of the bar. There is only one
// real bar (ActiveScreen): a second one would cost as much memory again. Each
// screen keeps the last picture of the bar on it. It is taken when the bar has
// come to rest and once a minute for the clock; between that nothing is drawn.
Item {
    id: root

    required property var settings
    required property var island

    // The screen that has the bar, or gets it now: then its picture stands in
    // for it, sharp.
    property string activeName: ""
    property bool travelling: false
    // Names of the screens an app fills: Hyprland puts a new layer above that.
    property var filled: []
    property var screens: Quickshell.screens

    // Nothing is open or shown for a moment: the bar looks as it mostly does.
    property bool resting: true

    // The window with the bar is there: without it no picture can be taken.
    property bool drawn: true
    onDrawnChanged: if (root.drawn) soon.restart()

    // The lock screen copies the screens: the pictures would stay in that as a
    // smudge.
    property bool concealed: false
    readonly property bool showing: root.several && root.taken && !root.concealed

    readonly property bool several: root.screens.length > 1

    // Turns an item into a picture. Tests replace it.
    property var grabber: (item, size, done) => item.grabToImage(done, size)

    // Screen -> its picture (kept, or its address stops working) and the place
    // of that in the window: x from the middle, y from the top. Replaced as a
    // whole.
    property var pictures: ({})
    readonly property bool taken: Object.keys(root.pictures).length > 0
    readonly property var nothing: ({ picture: null, place: Qt.rect(0, 0, 0, 0) })

    // What the bar shows at rest. Another value: another picture.
    property string content: ""
    onContentChanged: soon.restart()
    readonly property int margin: 20

    width: 0
    height: 0
    clip: true

    function stripAt(index) {
        return strips.objectAt(index)
    }

    // =================================
    // THE PICTURES
    // =================================

    // `everywhere`: the others have the wrong time on them.
    function refresh(everywhere) {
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
        const name = root.activeName

        const part = Qt.rect(x - at.x, y - at.y, w, h)

        // Another part is drawn once before it is taken: at first the old one
        // would be stretched over it.
        if (shot.sourceRect !== part) {
            shot.then = null
            shot.sourceRect = part
            shot.width = w
            shot.height = h
            shot.scheduleUpdate()
            again.everywhere = again.everywhere || everywhere
            again.restart()
            return
        }

        shot.then = () => root.grabber(shot, Qt.size(w, h), result => {
            // The place may have changed again meanwhile.
            if (!result || !result.url || !root.resting || name !== root.activeName || shot.width !== w || shot.height !== h)
                return

            const fresh = { picture: result, place: Qt.rect(x - middle, y, w, h) }
            const next = {}

            for (const screen of root.screens)
                next[screen.name] = !everywhere && screen.name !== name && root.pictures[screen.name] || fresh
            root.pictures = next
        })
        shot.scheduleUpdate()
    }

    onRestingChanged: if (root.resting) soon.restart()
    onActiveNameChanged: soon.restart()
    onSeveralChanged: {
        root.pictures = {}
        soon.restart()
    }
    Component.onCompleted: soon.restart()

    // Once what moves has settled.
    Timer {
        id: soon
        interval: 500
        onTriggered: root.refresh(false)
    }

    Timer {
        id: again

        property bool everywhere: false

        interval: 50
        onTriggered: {
            const all = again.everywhere

            again.everywhere = false
            root.refresh(all)
        }
    }

    // Just after each full minute.
    Timer {
        id: minute
        running: root.several
        interval: 60000
        onRunningChanged: if (running) interval = 60500 - Date.now() % 60000
        onTriggered: {
            root.refresh(true)
            interval = 60500 - Date.now() % 60000
            restart()
        }
    }

    ShaderEffectSource {
        id: shot
        sourceItem: root.several ? root.island : null
        live: false
        visible: root.several

        // Only what is drawn with the new size may be taken.
        property var then: null
        onScheduledUpdateCompleted: {
            const next = shot.then

            shot.then = null
            if (next !== null)
                next()
        }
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
            readonly property var own: root.pictures[modelData.name] || root.nothing
            readonly property bool standsIn: root.travelling && modelData.name === root.activeName

            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            // Never changes when a popup opens or closes.
            // Large enough from the start: see `frame`.
            implicitHeight: Math.max(root.settings.idleReservedTopHeight, root.several ? Math.max(128, strip.own.place.y + strip.own.place.height + root.margin) : 0)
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
                    NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                }

                anchors.fill: parent

                // Gone at once when the bar itself is there: it is the same. Not
                // quite 0, so that it stays drawn and is there in the first
                // frame it is needed.
                visible: root.showing && root.filled.indexOf(strip.modelData.name) < 0
                opacity: strip.away || strip.standsIn ? 1 - 0.2 * still.amount : 0.004

                // As large as the window, and made again with it: the effect keeps
                // the size it is first drawn with and stretches what comes later.
                Loader {
                    id: frame
                    anchors.fill: parent

                    function anew() {
                        frame.active = false
                        frame.active = Qt.binding(() => root.several && frame.width > 0 && frame.height > 0)
                    }

                    active: root.several && frame.width > 0 && frame.height > 0
                    onWidthChanged: frame.anew()
                    onHeightChanged: frame.anew()

                    sourceComponent: Item {
                        Item {
                            id: image
                            anchors.fill: parent
                            layer.enabled: true
                            visible: false

                            Image {
                                x: Math.round(parent.width / 2 + strip.own.place.x)
                                y: strip.own.place.y
                                width: strip.own.place.width
                                height: strip.own.place.height
                                source: strip.own.picture !== null ? strip.own.picture.url : ""
                                cache: false
                                retainWhileLoading: true
                            }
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
    }
}
