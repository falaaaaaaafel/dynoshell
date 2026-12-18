import QtQuick

Item {
    id: root

    required property var settings
    required property string title
    required property bool value

    property string description: ""

    signal valueEdited(bool nextValue)

    width: parent ? parent.width : 360
    height: 60

    Column {
        anchors.left: parent.left
        anchors.right: switchTrack.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter

        spacing: 4

        Text {
            textFormat: Text.PlainText
            text: root.title

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.description

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: 10

            wrapMode: Text.WordWrap
        }
    }

    Rectangle {
        id: switchTrack

        width: 44
        height: 26

        radius: 13

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        color:
            root.value
            ? root.settings.popupColors.common.accent
            : root.settings.popupColors.common.surfaceContainerHigh

        Rectangle {
            width: 18
            height: 18

            radius: 9

            x: root.value ? 23 : 3
            y: 4

            color: "#FFFFFF"
        }
    }

    MouseArea {
        anchors.fill: parent

        cursorShape: Qt.PointingHandCursor

        onClicked:
            root.valueEdited(!root.value)
    }
}