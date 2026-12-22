import QtQuick
import QtQuick.Shapes
import "../theme/Oklch.js" as Oklch

// The coloured header card of a popup (R56): a diagonal gradient in the
// palette's accent, lit from the top left, a second hue glowing in the far
// corner and a thin light rim. The colours come from Oklch.hero(), which
// keeps white text readable on every palette (tests/unit/oklch.test.cjs).
// Use `ink` and `inkSoft` for text on it and `chip` for buttons.
//
// Drawn once per colour or size change: no timer and no animation.
Item {
    id: root

    property color accent: "#0A84FF"
    property real radius: 18

    readonly property var tones: Oklch.hero(root.accent)
    readonly property color ink: root.tones.ink
    readonly property color inkSoft: root.tones.inkSoft
    readonly property color chip: root.tones.chip

    // The rim is one device pixel inside the edge, with a concentric corner.
    readonly property real rimWidth: 1

    readonly property real reach: Math.max(root.width, root.height)

    default property alias content: contentItem.data

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // The gradient, top left to bottom right.
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: root.width; y2: root.height
                GradientStop { position: 0; color: root.tones.top }
                GradientStop { position: 1; color: root.tones.bottom }
            }
            PathRectangle { width: root.width; height: root.height; radius: root.radius }
        }

        // A soft light falling from above the top-left corner.
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: root.width * 0.15; centerY: -root.height * 0.25
                centerRadius: root.reach * 0.8
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: root.tones.light }
                GradientStop { position: 1; color: "transparent" }
            }
            PathRectangle { width: root.width; height: root.height; radius: root.radius }
        }

        // The second hue glowing in the bottom-right corner.
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: root.width; centerY: root.height * 1.1
                centerRadius: root.reach * 0.7
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: root.tones.glow }
                GradientStop { position: 1; color: "transparent" }
            }
            PathRectangle { width: root.width; height: root.height; radius: root.radius }
        }

        // The rim: the ring between the edge and a concentric inner edge,
        // bright at the top and gone by the middle.
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: 0; y2: root.height * 0.6
                GradientStop { position: 0; color: root.tones.rim }
                GradientStop { position: 1; color: "transparent" }
            }
            PathRectangle { width: root.width; height: root.height; radius: root.radius }
            PathRectangle {
                x: root.rimWidth; y: root.rimWidth
                width: root.width - 2 * root.rimWidth
                height: root.height - 2 * root.rimWidth
                radius: Math.max(0, root.radius - root.rimWidth)
            }
        }
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
