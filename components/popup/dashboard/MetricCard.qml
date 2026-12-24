import QtQuick
import "../../theme"

// Live metric card: caption, large value, secondary line and a sparkline that
// sits behind the text at the bottom of the card.
SmoothRectangle {
    id: root

    required property var settings

    smoothness: settings.cornerSmoothness

    property string label: ""
    property string value: "--"
    property string detail: ""

    property var history: []
    property var history2: []

    property real maxValue: 100
    property real floor: 1

    property color accentColor: settings.dashboardAccent
    property color accent2Color: settings.popupColors.common.secondaryText

    // Colour dots before the value and the detail line say which line is
    // which (the detail line is the second series, when there is one).
    property bool legendDots: false

    color: Qt.tint(settings.popupColors.common.surfaceContainerHigh,
                   Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, settings.isDarkAppearance ? 0.12 : 0.10))
    clip: true
    antialiasing: true

    Sparkline {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        height: parent.height * 0.5
        bottomRadius: root.corners.lower
        cornerPower: root.power

        values: root.history2
        maxValue: root.maxValue
        floor: root.floor
        lineColor: root.accent2Color
        fillColor: Qt.rgba(root.accent2Color.r, root.accent2Color.g, root.accent2Color.b, 0.22)
        visible: root.history2.length > 1
    }

    Sparkline {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        height: parent.height * 0.5
        bottomRadius: root.corners.lower
        cornerPower: root.power

        values: root.history
        maxValue: root.maxValue
        floor: root.floor
        lineColor: root.accentColor
        fillColor: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.38)
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.topMargin: 9

        spacing: 1

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.label

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupLabelFontSize

            elide: Text.ElideRight
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.value
            leftPadding: root.legendDots ? 13 : 0

            color: root.settings.popupColors.common.text

            Rectangle {
                visible: root.legendDots
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 4
                color: root.accentColor
            }

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupValueFontSize + 6
            font.weight: Font.DemiBold

            elide: Text.ElideRight
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.detail
            leftPadding: root.legendDots ? 13 : 0

            color: root.settings.popupColors.common.secondaryText

            Rectangle {
                visible: root.legendDots
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 4
                color: root.accent2Color
            }

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupLabelFontSize

            elide: Text.ElideRight
        }
    }
}
