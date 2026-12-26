import QtQuick
import QtQuick.Shapes

import "../layout"

// The battery at the right end of the idle Island: a ring filled clockwise from
// the top, with the percentage in the middle, or a bolt while it charges. It is
// as tall as the cover at the other end and grows with it, but stays round.
//
// It is drawn once, at its largest size, and scaled: while the Island grows,
// nothing is laid out again and the number does not jump from one font size to
// the next. At rest nothing moves.
Item {
    id: root

    required property var settings

    // 0-100.
    property int percent: 0
    // PowerRules.ringKind: "normal", "eco", "low", "charging" or "plugged".
    property string kind: "normal"

    property real diameter: 22
    property real fullDiameter: root.diameter

    readonly property bool full: root.percent >= 100
    readonly property bool boltShown: root.kind === "charging" && !root.full

    // [track, ring, number]. The Island is dark where its clock is light.
    readonly property color ink: root.settings.idleColors.clockColor
    readonly property bool onDark: root.ink.hslLightness > 0.5
    readonly property var tones: root.onDark
        ? {
            normal: [Qt.alpha(root.ink, 0.23), root.ink, root.ink],
            green: ["#17402A", "#32D65F", "#7BF09C"],
            eco: ["#4A3F10", "#FFD426", "#FFD426"],
            low: ["#4A1A17", "#FF6B61", "#FFB3AD"]
        }
        : {
            normal: [Qt.alpha(root.ink, 0.16), root.ink, root.ink],
            green: ["#CDEBD6", "#1FA34A", "#0A5224"],
            eco: ["#F3E3A6", "#C79A00", "#574300"],
            low: ["#F6D0CC", "#D2121F", "#9C0E17"]
        }
    readonly property var tone: root.tones[root.kind === "charging" || root.kind === "plugged" ? "green" : root.kind] ?? root.tones.normal

    readonly property color trackColor: root.tone[0]
    readonly property color ringColor: root.tone[1]
    readonly property color numberColor: root.tone[2]

    // For tests.
    readonly property alias face: face
    readonly property alias number: number
    readonly property alias bolt: bolt

    Accessible.role: Accessible.StaticText
    Accessible.name: "Battery " + root.percent + " %" + (root.kind === "charging" ? ", charging" : root.kind === "plugged" ? ", plugged in" : "")

    implicitWidth: root.diameter
    implicitHeight: root.diameter

    width: root.diameter
    height: root.diameter

    Item {
        id: face

        readonly property real size: root.fullDiameter
        readonly property real stroke: size * 5 / 51
        readonly property real arc: (size - stroke) / 2

        anchors.centerIn: parent

        width: size
        height: size
        scale: size > 0 ? root.diameter / size : 1

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: root.trackColor
                strokeWidth: face.stroke

                PathAngleArc {
                    centerX: face.size / 2
                    centerY: face.size / 2
                    radiusX: face.arc
                    radiusY: face.arc
                    startAngle: -90
                    sweepAngle: 360
                }
            }

            ShapePath {
                fillColor: "transparent"
                strokeColor: root.percent > 0 ? root.ringColor : "transparent"
                strokeWidth: face.stroke
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: face.size / 2
                    centerY: face.size / 2
                    radiusX: face.arc
                    radiusY: face.arc
                    startAngle: -90
                    sweepAngle: Math.max(0.01, Math.min(100, root.percent) * 3.6)
                }
            }
        }

        CentredGlyphText {
            id: number

            text: String(root.percent)
            color: root.numberColor
            opacity: root.boltShown ? 0 : 1

            font.family: root.settings.fontFamily
            font.pixelSize: Math.max(1, Math.round(face.size * (root.full ? 17 : 21) / 51))
            font.weight: Font.Bold
            font.letterSpacing: -face.size * 0.012
            font.features: { "tnum": 1 }
        }

        Shape {
            id: bolt

            readonly property real unit: face.size * 26 / 60 / 21

            anchors.centerIn: parent
            width: 12.4 * unit
            height: 21 * unit

            opacity: root.boltShown ? 1 : 0
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: root.numberColor
                strokeWidth: -1

                PathPolyline {
                    path: [[8, 0], [0, 12], [5.4, 12], [4, 21], [12.4, 8.4], [6.8, 8.4], [8, 0]]
                        .map(p => Qt.point(p[0] * bolt.unit, p[1] * bolt.unit))
                }
            }
        }
    }
}
