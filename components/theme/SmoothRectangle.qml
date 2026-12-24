import QtQuick
import "../layout/CornerShape.js" as CornerShape

// A Rectangle with the corners chosen in Settings > Island > Shape. `radius`
// means what it means for a Rectangle; `smoothness` makes a squircle of it that
// looks as round (CornerShape.reach). With `hang` it becomes a notch: its top
// edge lies against the screen's, with shoulders that curve outwards.
//
// Without either it is a plain Rectangle, and also with Qt's software renderer,
// which has no shaders.
Item {
    id: root

    property color color: "#ffffff"

    // A second colour makes a gradient from `color` at the top to this one at
    // the bottom, or from left to right.
    property color endColor: root.color
    property bool sideways: false

    property real radius: 0

    // 0 (circles) to 1. Settings: IslandSettings.cornerSmoothness.
    property real smoothness: 0

    // 0 (free) to 1 (a notch). Between them the shoulders draw in and the upper
    // corners grow round.
    property real hang: 0

    // border.width and border.color, inside the edge as in a Rectangle.
    readonly property SmoothBorder border: SmoothBorder {}

    readonly property real power: CornerShape.power(root.smoothness)
    readonly property var corners: CornerShape.corners(root.radius, root.power, root.width, root.height, root.hang)

    // How far the shoulders stick out on the left and on the right.
    readonly property real shoulder: Math.max(0, -root.corners.upper)

    // The corner of a plain rounded rectangle that looks the same.
    readonly property real roundRadius: CornerShape.roundRadius(root.corners.lower, root.power)

    readonly property bool shaded: (root.smoothness > 0 || root.hang > 0) && GraphicsInfo.api !== GraphicsInfo.Software

    antialiasing: true

    Rectangle {
        anchors.fill: parent

        visible: !root.shaded
        antialiasing: root.antialiasing

        color: root.color
        gradient: Qt.colorEqual(root.endColor, root.color) ? null : plainGradient
        radius: root.smoothness > 0 || root.hang > 0 ? root.roundRadius : root.radius
        topLeftRadius: root.hang > 0.5 ? 0 : undefined
        topRightRadius: root.hang > 0.5 ? 0 : undefined

        border.width: root.border.width
        border.color: root.border.color
    }

    Gradient {
        id: plainGradient

        orientation: root.sideways ? Gradient.Horizontal : Gradient.Vertical

        GradientStop { position: 0; color: root.color }
        GradientStop { position: 1; color: root.endColor }
    }

    Loader {
        active: root.shaded

        // One pixel around the shape for its soft edge, and the shoulders.
        // Nothing above a notch: that is where the screen ends.
        x: -1 - root.shoulder
        y: root.corners.upper > 0 || root.hang <= 0 ? -1 : 0
        width: root.width - 2 * x
        height: root.height + 1 - y

        sourceComponent: ShaderEffect {
            readonly property real power: root.power
            readonly property real reach: root.corners.lower
            readonly property real upper: root.corners.upper
            readonly property real strokeWidth: root.border.width
            readonly property size frame: Qt.size(width, height)
            readonly property rect box: Qt.rect(-parent.x, -parent.y, root.width, root.height)
            readonly property color fill: root.color
            readonly property color fillEnd: root.endColor
            readonly property point along: root.sideways ? Qt.point(1, 0) : Qt.point(0, 1)
            readonly property color stroke: root.border.color

            fragmentShader: Qt.resolvedUrl("../../assets/ui-shaders/corner.frag.qsb")
        }
    }
}
