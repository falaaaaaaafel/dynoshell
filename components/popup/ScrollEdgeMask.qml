import QtQuick
import QtQuick.Effects

// Makes a scrolling view dissolve into whatever is behind it at its top and
// bottom edge, by masking the view itself (alpha) instead of painting strips of
// the surface colour over it. Nothing has to match the colour, translucency or
// tint of the panel behind, so no hard edges or boxes can show.
//
// The fade grows with the scroll distance (0 at the start, `fadeSize` after
// `fadeSize` pixels), so it never pops in. While the content fits, `active` is
// false and no layer is created.
//
// Usage, in the item that holds the view:
//
//     ListView {
//         id: list
//         layer.enabled: edgeMask.active
//         layer.effect: edgeMask.effect
//     }
//     ScrollEdgeMask { id: edgeMask; view: list }
Item {
    id: root

    // Any Flickable (ListView, GridView, Flickable).
    required property var view

    property real fadeSize: 36

    // How transparent the very edge becomes (1 = fully).
    property real strength: 0.96

    readonly property bool active:
        view !== null
        && view.contentHeight > view.height + 1

    // The effect for `layer.effect`. A soft alpha mask needs a threshold of 0.5
    // with a spread of 1.0; the defaults (0 / 0) would make it all-or-nothing.
    readonly property Component effect: MultiEffect {
        maskEnabled: true
        maskSource: maskRoot
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    readonly property real topFade:
        active
        ? fadeLength(view.contentY - view.originY)
        : 0

    readonly property real bottomFade:
        active
        ? fadeLength(
            view.contentHeight - view.height
            - (view.contentY - view.originY)
        )
        : 0

    function fadeLength(distance) {
        return Math.max(0, Math.min(1, distance / Math.max(1, fadeSize)))
            * Math.min(fadeSize, view.height / 2)
    }

    readonly property alias maskItem: maskRoot

    // Takes no room. This item stays "visible" on purpose: a layer source
    // inside a hidden parent is not rendered, so only the mask item hides.
    width: 0
    height: 0

    Item {
        id: maskRoot

        width: root.view ? root.view.width : 0
        height: root.view ? root.view.height : 0

        layer.enabled: true
        visible: false

        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                orientation: Gradient.Vertical

                GradientStop {
                    position: 0
                    color: Qt.rgba(0, 0, 0, 1 - root.strength * (root.topFade > 0 ? 1 : 0))
                }

                GradientStop {
                    position: maskRoot.height > 0
                              ? Math.min(0.5, root.topFade / maskRoot.height)
                              : 0
                    color: "#FF000000"
                }

                GradientStop {
                    position: maskRoot.height > 0
                              ? Math.max(0.5, 1 - root.bottomFade / maskRoot.height)
                              : 1
                    color: "#FF000000"
                }

                GradientStop {
                    position: 1
                    color: Qt.rgba(0, 0, 0, 1 - root.strength * (root.bottomFade > 0 ? 1 : 0))
                }
            }
        }
    }
}
