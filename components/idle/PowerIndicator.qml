import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

import "../data/PowerRules.js" as PowerRules

// Charging state next to the idle clock.
//
//   "charging"  a green lightning bolt, glowing, blinking very slowly (4 s)
//   "plugged"   a white dot, glowing, blinking slowly (2.4 s)
//   ""          nothing (not even space)
//
// The blink runs only while the indicator is shown, and not at all when
// animations are off, motion is reduced or the low-resource mode is on; the
// glow stays then. It is drawn in small steps (PowerRules.BLINK_FRAME_MS)
// rather than on every screen refresh, because it runs for as long as the
// charger is plugged in: a full-rate fade kept the Island redrawing 60 times a
// second and cost about 12 % CPU on an older laptop.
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
    readonly property alias blinkTimer: blinkTimer
    property real pulse: 1.0
    property int blinkStep: 0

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

    Timer {
        id: blinkTimer

        interval: PowerRules.BLINK_FRAME_MS
        repeat: true
        running: root.blinking

        onRunningChanged: {
            root.blinkStep = 0
            root.pulse = 1.0
        }

        onTriggered: {
            // One full blink is two halves; start again after it.
            const frames = Math.max(1, Math.round(2 * root.halfCycle / interval))
            root.blinkStep = (root.blinkStep + 1) % frames
            root.pulse = PowerRules.blinkPulse(root.blinkStep * interval, root.halfCycle)
        }
    }
}
