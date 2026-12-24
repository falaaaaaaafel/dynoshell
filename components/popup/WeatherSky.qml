import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../theme"
import "../theme/WeatherSky.js" as Sky

// The Weather popup's hero sky (R60): a soft gradient that follows the
// weather and the time of day, one blurred sun or moon glow, thin haze and a
// fine texture (slanted rain streaks or soft snow dots). Colours, positions
// and the text shade come from WeatherSky.js (tests/unit/weather-sky.test.cjs
// checks white text keeps 4.5:1 on every sky).
//
// Still by design: the glow and haze drift into place once, over half a
// second, each time the popup opens (`play()`), then nothing moves. With
// motion turned off they are simply there.
Item {
    id: root

    objectName: "weatherSky"

    property int code: 0
    property bool isDay: true
    property real radius: 4
    property real smoothness: 0
    property bool motionEnabled: true

    readonly property var sky: Sky.sky(root.code, root.isDay)

    // How far across the card the text reaches (a fraction of the width):
    // the shade is full up to here, and the texture fades out towards it.
    property real textReach: 0.5

    function textureFade(x) {
        return Math.max(0, Math.min(1, (x - root.textReach * 0.6) / (root.textReach * 0.6)))
    }

    // 0 = settling in, 1 = at rest.
    property real settle: 1

    function play() {
        settleAnimation.stop()
        if (!root.motionEnabled) {
            root.settle = 1
            return
        }
        root.settle = 0
        settleAnimation.start()
    }

    NumberAnimation {
        id: settleAnimation
        target: root
        property: "settle"
        from: 0
        to: 1
        duration: 500
        easing.type: Easing.OutCubic
    }

    // Everything is drawn into this hidden layer, then masked once by the
    // card's rounded shape.
    Item {
        id: canvas

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: root.sky.top }
                GradientStop { position: 1; color: root.sky.bottom }
            }
        }

        // The sun or moon: a radial glow, no disc.
        Shape {
            id: glowShape

            readonly property real d: root.sky.glow.size * root.width

            x: root.sky.glow.x * root.width - d / 2
            y: root.sky.glow.y * root.height - d / 2
            width: d
            height: d
            opacity: root.sky.glow.alpha * root.settle
            scale: 0.9 + 0.1 * root.settle
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: glowShape.d / 2; centerY: glowShape.d / 2
                    centerRadius: glowShape.d / 2
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0; color: root.sky.glow.color }
                    GradientStop { position: 0.35; color: Qt.alpha(root.sky.glow.color, 0.55) }
                    GradientStop { position: 1; color: "transparent" }
                }
                PathRectangle { width: glowShape.d; height: glowShape.d; radius: glowShape.d / 2 }
            }
        }

        // Haze: soft elliptical bands, drifting a few pixels into place.
        Repeater {
            model: root.sky.haze

            delegate: Shape {
                id: band

                required property var modelData

                readonly property real w: modelData.w * root.width
                readonly property real h: modelData.h * root.height

                x: modelData.x * root.width - 8 * (1 - root.settle)
                y: modelData.y * root.height
                width: w
                height: w
                opacity: modelData.alpha * root.settle
                preferredRendererType: Shape.CurveRenderer
                transform: Scale { yScale: h / Math.max(1, w) }

                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: band.w / 2; centerY: band.w / 2
                        centerRadius: band.w / 2
                        focalX: centerX; focalY: centerY
                        GradientStop { position: 0; color: modelData.color }
                        GradientStop { position: 0.5; color: Qt.alpha(modelData.color, 0.5) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                    PathRectangle { width: band.w; height: band.w; radius: band.w / 2 }
                }
            }
        }

        // Rain: thin slanted streaks.
        Repeater {
            model: root.sky.texture === "rain" ? Sky.texture(root.sky.kind, root.sky.textureCount) : []

            delegate: Rectangle {
                required property var modelData

                x: modelData.x * root.width
                y: modelData.y * root.height
                width: 1
                height: modelData.length
                radius: 0.5
                rotation: Sky.RAIN_ANGLE
                color: "#ffffff"
                opacity: modelData.alpha * root.textureFade(modelData.x)
                antialiasing: true
            }
        }

        // Snow: soft dots.
        Repeater {
            model: root.sky.texture === "snow" ? Sky.texture(root.sky.kind, root.sky.textureCount) : []

            delegate: Rectangle {
                required property var modelData

                x: modelData.x * root.width - width / 2
                y: modelData.y * root.height - height / 2
                width: modelData.size
                height: width
                radius: width / 2
                color: "#ffffff"
                opacity: modelData.alpha * root.textureFade(modelData.x)
                antialiasing: true
            }
        }

        // The text shade: strong where the text is (left), gone on the right.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, root.sky.scrim) }
                GradientStop { position: root.textReach; color: Qt.rgba(0, 0, 0, root.sky.scrim) }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    Item {
        id: mask

        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true

        SmoothRectangle {
            anchors.fill: parent
            radius: root.radius
            smoothness: root.smoothness
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: canvas
        autoPaddingEnabled: false
        maskEnabled: true
        // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        maskSource: mask
    }

    readonly property alias canvas: canvas
    readonly property bool settling: settleAnimation.running
}
