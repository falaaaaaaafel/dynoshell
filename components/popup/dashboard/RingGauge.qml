import QtQuick
import QtQuick.Shapes

// Compact ring gauge card: arc + centred percentage + caption + detail line.
// Colours come from the popup palette so it follows dark/light mode.
Rectangle {
    id: root

    required property var settings

    property string label: ""
    property string detail: ""
    property real percent: 0
    property bool available: true

    // Percent at which the arc switches to the warning / error colour.
    property real warnAt: 75
    property real criticalAt: 90

    // Battery reads the other way round: low is bad.
    property bool lowIsBad: false

    readonly property real clamped: Math.max(0, Math.min(100, percent))

    readonly property color arcColor: {
        const c = root.settings.popupColors.common
        if (!available)
            return c.secondaryText
        const bad = lowIsBad ? 100 - clamped : clamped
        if (bad >= criticalAt)
            return c.error
        if (bad >= warnAt)
            return c.warning
        return root.settings.dashboardAccent
    }

    // Grows with the card, between 58 and 76 px.
    readonly property real ringSize:
        Math.max(58, Math.min(76, height - 62))

    readonly property real ringWidth: 6

    color: settings.popupColors.common.surfaceContainerHigh

    Item {
        id: ring

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.max(12, (root.height - root.ringSize - 40) / 2)

        width: root.ringSize
        height: root.ringSize

        Shape {
            anchors.fill: parent

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: root.settings.popupColors.common.surfaceContainer
                strokeWidth: root.ringWidth
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: root.ringSize / 2
                    centerY: root.ringSize / 2
                    radiusX: (root.ringSize - root.ringWidth) / 2
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: 360
                }
            }

            ShapePath {
                fillColor: "transparent"
                strokeColor: root.arcColor
                strokeWidth: root.ringWidth
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: root.ringSize / 2
                    centerY: root.ringSize / 2
                    radiusX: (root.ringSize - root.ringWidth) / 2
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle:
                        root.available
                        ? Math.max(0.1, 3.6 * root.clamped)
                        : 0

                    Behavior on sweepAngle {
                        NumberAnimation {
                            duration: root.settings.motion.global.motionEnabled ? 450 : 0
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent

            text:
                root.available
                ? Math.round(root.clamped) + "%"
                : "--"

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: Math.round(root.ringSize * 0.23)
            font.weight: Font.DemiBold
        }
    }

    Text {
        textFormat: Text.PlainText
        id: caption

        anchors.top: ring.bottom
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter

        width: parent.width - 12

        text: root.label

        horizontalAlignment: Text.AlignHCenter

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 11
        font.weight: Font.Medium

        elide: Text.ElideRight
    }

    Text {
        textFormat: Text.PlainText
        anchors.top: caption.bottom
        anchors.topMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter

        width: parent.width - 12

        text: root.detail

        horizontalAlignment: Text.AlignHCenter

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 9

        elide: Text.ElideRight
    }
}
