import QtQuick

// Live metric card: caption, large value, secondary line and a sparkline that
// sits behind the text at the bottom of the card.
Rectangle {
    id: root

    required property var settings

    property string label: ""
    property string value: "--"
    property string detail: ""

    property var history: []
    property var history2: []

    property real maxValue: 100
    property real floor: 1

    property color accentColor: settings.popupColors.common.accent
    property color accent2Color: settings.popupColors.common.secondaryText

    color: settings.popupColors.common.surfaceContainerHigh
    clip: true
    antialiasing: true

    Sparkline {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        height: parent.height * 0.36

        values: root.history2
        maxValue: root.maxValue
        floor: root.floor
        lineColor: Qt.rgba(root.accent2Color.r, root.accent2Color.g, root.accent2Color.b, 0.7)
        fillColor: "transparent"
        visible: root.history2.length > 1
    }

    Sparkline {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        height: parent.height * 0.36

        values: root.history
        maxValue: root.maxValue
        floor: root.floor
        lineColor: root.accentColor
        fillColor: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.18)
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

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupValueFontSize + 6
            font.weight: Font.DemiBold

            elide: Text.ElideRight
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.detail

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupLabelFontSize

            elide: Text.ElideRight
        }
    }
}
