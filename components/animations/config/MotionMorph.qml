
import QtQuick

QtObject {
    property string preset: "snappy"

    // Native Qt SpringAnimation physics.
    property real spring: 4.9
    property real damping: 0.23
    property real compactDamping: 0.23
    property real mass: 0.53

    // Maximum overshoot when returning to compact Idle.
    property real compactOvershootLimit: 0.015
    // Normalized progress uses a 0..1 range.
    property real epsilon: 0.005

    // Pixel tolerance for surface geometry matching.
    property real geometryEpsilon: 0.25

    // Timed-animation overshoot compatibility.
    property real bounceIntensity: 0.12
    property real customOvershoot: 0.25

    readonly property real resolvedOvershoot: {
        if (preset === "gentle-spring") {
            return Math.max(
                0,
                Math.min(0.8, bounceIntensity)
            )
        }

        if (preset === "custom") {
            return Math.max(
                0,
                Math.min(1.0, customOvershoot)
            )
        }

        return 0
    }
}
