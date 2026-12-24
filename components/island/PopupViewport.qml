import QtQuick

// The clipped area one island popup lives in. The island's surface grows
// and shrinks around it, and this area follows the surface.
//
// On close the content fades out and lifts a little, fast, at the start
// of the close. Without that the shrinking surface edge cut through the
// cards while they were still fully visible.
Item {
    id: root

    required property bool open
    required property bool closing
    required property var motion

    // The island surface it is cut from, and where in it the popup starts:
    // `gap` below the module row, `bottomInset` above the surface's bottom
    // edge. Horizontally it is centred on the surface; `width` is the
    // popup's own.
    required property var surfaceItem
    required property real moduleHeight
    property real gap: 0
    property real bottomInset: 0

    // Below 1 the popup is drawn smaller, for a screen that is too low for it
    // (Island.popupFit). It is laid out in `innerWidth` and then scaled.
    property real fit: 1
    readonly property real innerWidth: width / fit

    // There is room for all of a popup of this height.
    function holds(popupHeight) {
        return height >= popupHeight * fit - 1
    }

    // Open, or still closing.
    readonly property bool shown: open || closing

    x: surfaceItem.x + (surfaceItem.width - width) / 2
    y: moduleHeight + gap
    height: Math.max(0, surfaceItem.height - y - bottomInset)

    // What the popup makes the corners of its cards from. Popups stay loaded, so
    // a closed one must not work them out again at every step of the Island's
    // morph: it hears of the corners when it is shown.
    readonly property real surfaceRadius: visible ? surfaceItem.radius / fit : 0

    default property alias content: body.data

    readonly property bool fading: closing && !open

    // For tests: how far the content has faded, and how tall it is.
    readonly property real contentOpacity: body.opacity
    readonly property real contentHeight: body.childrenRect.height

    // A dialog's SurfaceScrim turns this on so its dim reaches the island's
    // edges (R57); nothing moves while a dialog is up.
    property bool dialogShown: false

    clip: !dialogShown

    Item {
        id: body

        width: root.innerWidth
        height: root.height / root.fit

        scale: root.fit
        transformOrigin: Item.TopLeft

        // The Control Centre grows and shrinks while it is open.
        Behavior on scale {
            enabled: root.visible && root.motion.motionEnabled

            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        opacity: root.fading ? 0 : 1

        Behavior on opacity {
            enabled: root.motion.motionEnabled

            NumberAnimation {
                duration: 90
                easing.type: Easing.OutCubic
            }
        }

        transform: Translate {
            y: root.fading && root.motion.motionEnabled ? -8 : 0

            Behavior on y {
                enabled: root.motion.motionEnabled

                NumberAnimation {
                    duration: 90
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
