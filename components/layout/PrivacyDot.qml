import QtQuick
import QtQuick.Effects

// A small glowing dot that blinks slowly: red while an app uses the
// microphone, orange while the screen is being recorded. It takes no space
// while hidden.
//
// The blink runs only while the dot is shown, and not at all when animations
// are off, motion is reduced or the low-resource mode is on; the glow stays.
Item {
    id: root

    required property var settings

    property bool active: false
    property color color: "#FF453A"

    // Height of the row it sits in (the dot is centred in it).
    property real slotHeight: root.settings.pillHeight

    // Length of half a blink (dim, then bright again), in milliseconds.
    property int halfCycle: 1400

    readonly property real dotSize: Math.max(6, Math.round(root.settings.clockFontSize * 0.45))

    readonly property bool blinking:
        root.active
        && root.settings.motion.global.motionEnabled
        && !root.settings.motion.global.lowResourceMode

    // For tests.
    property real pulse: 1.0

    visible: root.active

    implicitWidth: root.dotSize
    implicitHeight: root.slotHeight

    width: implicitWidth
    height: implicitHeight

    Rectangle {
        id: dot

        anchors.centerIn: parent

        width: root.dotSize
        height: root.dotSize
        radius: width / 2

        color: root.color
        antialiasing: true

        opacity: root.pulse

        // The glow is a soft shadow of the dot in its own colour.
        layer.enabled: root.active
        layer.samples: 4
        layer.effect: MultiEffect {
            autoPaddingEnabled: true

            shadowEnabled: true
            shadowColor: root.color
            shadowOpacity: 0.95
            shadowBlur: 1.0
            shadowScale: 1.35
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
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
            to: 0.3
            duration: root.halfCycle
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            target: root
            property: "pulse"
            from: 0.3
            to: 1.0
            duration: root.halfCycle
            easing.type: Easing.InOutSine
        }
    }
}
