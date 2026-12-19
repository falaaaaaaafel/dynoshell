import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// Charging state next to the idle clock.
//
//   "charging"  a green lightning bolt, glowing, blinking very slowly (4 s)
//   "plugged"   a white dot, glowing, blinking slowly (2.4 s)
//   ""          nothing (not even space)
//
// The blink runs only while the indicator is shown, and not at all when
// animations are off, motion is reduced or the low-resource mode is on; the
// glow stays then.
Item {
    id: root

    required property var settings

    // "", "charging" or "plugged" (PowerManager.chargeMode).
    property string mode: ""

    readonly property bool charging: root.mode === "charging"
    readonly property bool plugged: root.mode === "plugged"
    readonly property bool active: root.charging || root.plugged

    // Same green as the battery glyph; the dot takes the clock's colour, so it
    // is white on the dark Island and stays visible on the light one.
    readonly property color boltColor: "#30D158"
    readonly property color dotColor: root.settings.idleColors.clockColor
    readonly property color glowColor: root.charging ? root.boltColor : root.dotColor

    readonly property bool blinking:
        root.active
        && root.settings.motion.global.motionEnabled
        && !root.settings.motion.global.lowResourceMode

    // Length of half a blink (dim, then bright again), in milliseconds.
    readonly property int halfCycle: root.charging ? 2000 : 1200

    // Glyph size follows the clock text.
    readonly property real boltHeight: Math.round(root.settings.clockFontSize * 0.95)
    readonly property real boltWidth: Math.round(root.boltHeight * 0.62)
    readonly property real dotSize: Math.max(5, Math.round(root.settings.clockFontSize * 0.4))

    // For tests.
    readonly property alias glyph: glyphItem
    property real pulse: 1.0

    visible: root.active

    implicitWidth: root.charging ? root.boltWidth : root.dotSize
    implicitHeight: root.settings.pillHeight

    width: implicitWidth
    height: implicitHeight

    Item {
        id: glyphItem

        anchors.centerIn: parent

        width: root.charging ? root.boltWidth : root.dotSize
        height: root.charging ? root.boltHeight : root.dotSize

        opacity: root.pulse

        // The glow is a soft shadow of the glyph in its own colour.
        layer.enabled: root.active
        layer.samples: 4
        layer.effect: MultiEffect {
            autoPaddingEnabled: true

            shadowEnabled: true
            shadowColor: root.glowColor
            shadowOpacity: 0.95
            shadowBlur: 1.0
            shadowScale: 1.25
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }

        Shape {
            anchors.fill: parent

            visible: root.charging

            ShapePath {
                fillColor: root.boltColor
                strokeWidth: -1

                // The same bolt as the battery glyph, in a 1 x 1 box.
                PathPolyline {
                    path: [
                        Qt.point(glyphItem.width * 0.60, 0),
                        Qt.point(0, glyphItem.height * 0.58),
                        Qt.point(glyphItem.width * 0.46, glyphItem.height * 0.58),
                        Qt.point(glyphItem.width * 0.34, glyphItem.height),
                        Qt.point(glyphItem.width, glyphItem.height * 0.38),
                        Qt.point(glyphItem.width * 0.54, glyphItem.height * 0.38),
                        Qt.point(glyphItem.width * 0.60, 0)
                    ]
                }
            }
        }

        Rectangle {
            anchors.fill: parent

            visible: root.plugged
            radius: width / 2
            color: root.dotColor
            antialiasing: true
        }
    }

    SequentialAnimation {
        running: root.blinking
        loops: Animation.Infinite

        onRunningChanged: if (!running) root.pulse = 1.0

        NumberAnimation {
            target: root
            property: "pulse"
            from: 1.0
            to: 0.35
            duration: root.halfCycle
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            target: root
            property: "pulse"
            from: 0.35
            to: 1.0
            duration: root.halfCycle
            easing.type: Easing.InOutSine
        }
    }
}
