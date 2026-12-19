import QtQuick

// Pick one of a few options, shown as a row of buttons.
// options: [{ value: "celsius", label: "Celsius" }, ...]
Column {
    id: root

    required property var settings
    required property string title
    required property var options
    required property string value

    signal valueEdited(string nextValue)

    width: parent ? parent.width : 360
    spacing: 8

    Text {
        textFormat: Text.PlainText
        text: root.title

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: root.options

            delegate: Rectangle {
                required property var modelData

                width: 96
                height: 34

                radius: 10

                color: root.value === modelData.value
                    ? root.settings.popupColors.common.accentContainer
                    : root.settings.popupColors.common.surfaceContainerHigh

                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent

                    text: parent.modelData.label

                    color: root.settings.popupColors.common.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: 11
                }

                MouseArea {
                    anchors.fill: parent

                    cursorShape: Qt.PointingHandCursor

                    onClicked: root.valueEdited(parent.modelData.value)
                }
            }
        }
    }
}
