import QtQuick

// Battery glyph: one rounded body with a small nub on the right, a level fill
// that is cut straight at the percentage, and the number inside in one colour
// (dark on a light fill, light on a dark fill).
//
//   normal      fill follows `tintColor` (white on a dark Island, black on a light one)
//   charging    green fill, the number moves left and a bolt follows it
//   low power   yellow fill
//   <= 20 %     red fill
//
// The size is driven by `height`; the width keeps the proportions of the
// design (97.5 : 46). Colours are the ones of the battery mockup, in a dark
// and a light set; the set follows the brightness of `tintColor`.
Item {
    id: root

    required property var settings

    // -1 = no battery.
    property int percent: -1
    property bool charging: false
    property bool lowPower: false
    property bool showPercent: true

    property color tintColor: settings.textOnSurfaceColor

    readonly property bool available: percent >= 0
    readonly property real level: Math.max(0, Math.min(100, percent)) / 100

    // tintColor is light on a dark surface.
    readonly property bool darkSurface: luminance(tintColor) > 0.5

    // [fill, track, number] per state.
    readonly property var tones: darkSurface
        ? {
            normal: ["#FFFFFF", "#9A9AA2", "#0B0B0D"],
            charging: ["#32D65F", "#9DBFA6", "#04210C"],
            saver: ["#FFD426", "#BFB38A", "#221A00"],
            low: ["#FF6B61", "#BCA3A1", "#2A0300"]
        }
        : {
            normal: ["#0B0B0D", "#707078", "#FFFFFF"],
            charging: ["#34C759", "#B4DDBF", "#04210C"],
            saver: ["#FFCC00", "#EFE2AE", "#221A00"],
            low: ["#D2121F", "#86605F", "#FFFFFF"]
        }

    readonly property string kind:
        !available ? "normal"
        : charging ? "charging"
        : lowPower ? "saver"
        : percent <= 20 ? "low"
        : "normal"

    readonly property color fillColor: tones[kind][0]
    readonly property color trackColor: tones[kind][1]
    readonly property color numberColor: tones[kind][2]

    function luminance(c) {
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
    }

    // One design unit: the design is 46 units high.
    readonly property real unit: height / 46

    implicitHeight: 14
    implicitWidth: Math.round(height * 97.5 / 46)

    readonly property real bodyWidth: 92 * unit
    readonly property real bodyRadius: 16 * unit

    // The outline of the battery in one colour: body and nub.
    component Silhouette: Item {
        property color color

        width: root.width
        height: root.height

        Rectangle {
            width: root.bodyWidth
            height: root.height

            radius: root.bodyRadius
            color: parent.color

            antialiasing: true
        }

        Rectangle {
            // Starts inside the body so that the two are one shape.
            x: root.bodyWidth - 4 * root.unit
            y: 18 * root.unit

            width: 9.5 * root.unit
            height: 10 * root.unit

            radius: 5 * root.unit
            color: parent.color

            antialiasing: true
        }
    }

    Silhouette {
        color: root.trackColor
    }

    // The fill is the same shape cut at the level.
    Item {
        width: root.available ? root.width * root.level : 0
        height: root.height

        clip: true

        Silhouette {
            color: root.fillColor
        }

        Behavior on width {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }
    }

    // Number (with a bolt after it while charging).
    Text {
        id: number

        visible: root.showPercent && root.available

        // Centre of the number: the middle of the body, or further left when a bolt follows.
        x: (root.charging ? 38.5 : 46) * root.unit - width / 2
        y: (root.height - height) / 2 - root.height * 0.01

        text: root.percent
        textFormat: Text.PlainText

        color: root.numberColor

        font.family: root.settings.fontFamily
        font.pixelSize: Math.max(1, Math.round(root.height * 29 / 46))
        font.weight: Font.Bold
        font.letterSpacing: -0.8 * root.unit
    }

    Canvas {
        id: bolt

        visible: root.charging && root.available

        // After the number (1, 2 or 3 digits), or centred when there is no number.
        x: (root.showPercent ? [52, 59, 67.5][Math.max(0, Math.min(2, String(root.percent).length - 1))] : 46 - 6.2) * root.unit
        y: 12.5 * root.unit

        width: 12.4 * root.unit
        height: 21 * root.unit

        property color ink: root.numberColor

        onInkChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            const s = width / 12.4

            ctx.reset()
            ctx.fillStyle = bolt.ink
            ctx.beginPath()
            ctx.moveTo(8 * s, 0)
            ctx.lineTo(0, 12 * s)
            ctx.lineTo(5.4 * s, 12 * s)
            ctx.lineTo(4 * s, 21 * s)
            ctx.lineTo(12.4 * s, 8.4 * s)
            ctx.lineTo(6.8 * s, 8.4 * s)
            ctx.closePath()
            ctx.fill()
        }
    }
}
