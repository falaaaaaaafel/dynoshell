import QtQuick
import QtQuick.Shapes
import "../layout/Plot.js" as Plot

// A 270-degree gauge for a coloured header card (R56): a faint white track
// and a white arc from seven-thirty, clockwise, filling `fraction` of it.
// The geometry is Plot.js's (tests/unit/plot.test.cjs). Put the reading in
// the middle as children. The arc moves to a new value with an ease-out of
// Spring-like length and then rests; it never loops.
Item {
    id: root

    property real fraction: 0
    property real stroke: 7
    property color ink: "#FFFFFF"
    property real trackAlpha: 0.24

    readonly property real span: 270
    readonly property real start: Plot.qtAngle(Plot.gaugeStart(root.span))
    readonly property real r: (Math.min(width, height) - stroke) / 2

    property real shown: Plot.clamp(root.fraction, 0, 1)
    Behavior on shown { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

    default property alias content: middle.data

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.trackAlpha)
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.r; radiusY: root.r
                startAngle: root.start
                sweepAngle: root.span
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: root.shown > 0 ? root.ink : "transparent"
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.r; radiusY: root.r
                startAngle: root.start
                sweepAngle: Math.max(0.01, Plot.sweep(root.shown, root.span))
            }
        }
    }

    Item {
        id: middle
        anchors.fill: parent
    }
}
