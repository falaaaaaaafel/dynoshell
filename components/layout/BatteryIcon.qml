import QtQuick

// iOS-style battery glyph: translucent outlined body, a level fill that
// follows the percentage, the number "knocked out" of the fill, and a cap.
//
//   normal      fill = tintColor (follows light / dark)
//   charging    green fill and a bolt
//   low power   yellow fill
//   <= 20 %     red fill
//
// The size is driven by `height`; the width keeps the iOS proportions.
Item {
    id: root

    required property var settings

    // -1 = no battery.
    property int percent: -1
    property bool charging: false
    property bool lowPower: false
    property bool showPercent: true

    property color tintColor: settings.textOnSurfaceColor

    readonly property color chargingColor: "#30D158"
    readonly property color lowPowerColor: "#FFD60A"
    readonly property color criticalColor: "#FF453A"

    readonly property bool available: percent >= 0
    readonly property real level: Math.max(0, Math.min(100, percent)) / 100

    readonly property color fillColor: {
        if (!available)
            return tintColor
        if (charging)
            return chargingColor
        if (lowPower)
            return lowPowerColor
        if (percent <= 20)
            return criticalColor
        return tintColor
    }

    // Readable number colour on top of the fill (knockout look).
    readonly property color numberOnFill:
        luminance(fillColor) > 0.55 ? "#000000" : "#FFFFFF"

    function luminance(c) {
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
    }

    implicitHeight: 14
    implicitWidth: Math.round(height * 2.15)

    readonly property real capWidth: Math.max(1.5, height * 0.14)
    readonly property real capGap: Math.max(1, height * 0.08)
    readonly property real bodyWidth: width - capWidth - capGap
    readonly property real stroke: Math.max(1, height * 0.08)
    readonly property real inset: stroke + Math.max(0.5, height * 0.06)
    readonly property real bodyRadius: height * 0.3

    // Body outline.
    Rectangle {
        id: body

        width: root.bodyWidth
        height: root.height

        radius: root.bodyRadius

        color: "transparent"

        border.width: root.stroke
        border.color: root.tintColor
        opacity: 0.45

        antialiasing: true
    }

    // Cap.
    Rectangle {
        x: root.bodyWidth + root.capGap
        y: (root.height - height) / 2

        width: root.capWidth
        height: root.height * 0.36

        radius: width / 2

        color: root.tintColor
        opacity: 0.45

        antialiasing: true
    }

    // Level area (inside the outline).
    Item {
        id: levelArea

        x: root.inset
        y: root.inset

        width: root.bodyWidth - root.inset * 2
        height: root.height - root.inset * 2

        readonly property real fillWidth:
            root.available
            ? Math.max(height * 0.5, width * root.level)
            : 0

        Rectangle {
            id: fill

            width: levelArea.fillWidth
            height: parent.height

            radius: Math.max(0, root.bodyRadius - root.inset)

            color: root.fillColor

            antialiasing: true

            Behavior on width {
                enabled: root.settings.motion.global.motionEnabled

                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Number: one copy over the empty part (tint), one clipped to the
        // fill (contrast colour), so it stays readable across the boundary.
        Item {
            id: label

            anchors.fill: parent

            visible: root.showPercent && root.available

            readonly property string text:
                (root.charging && root.height >= 16 ? "\u26A1" : "")
                + root.percent

            component Number: Text {
                width: levelArea.width
                height: levelArea.height

                text: label.text

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter

                font.family: root.settings.fontFamily
                font.pixelSize: Math.round(root.height * 0.66)
                font.weight: Font.Bold
            }

            Number {
                color: root.tintColor
            }

            Item {
                width: fill.width
                height: parent.height

                clip: true

                Number {
                    color: root.numberOnFill
                }
            }
        }
    }

    // Bolt for the compact (no number) variant.
    Canvas {
        id: bolt

        visible: root.charging && !root.showPercent && root.available

        anchors.centerIn: levelArea

        width: root.height * 0.5
        height: root.height * 0.7

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = root.numberOnFill
            ctx.beginPath()
            ctx.moveTo(width * 0.60, 0)
            ctx.lineTo(0, height * 0.58)
            ctx.lineTo(width * 0.46, height * 0.58)
            ctx.lineTo(width * 0.34, height)
            ctx.lineTo(width, height * 0.38)
            ctx.lineTo(width * 0.54, height * 0.38)
            ctx.closePath()
            ctx.fill()
        }
    }
}
