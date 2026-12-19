import QtQuick

// A read-only line: a label on the left and its value on the right
// ("Kernel   6.12.1"). The value wraps when it is long.
Item {
    id: root

    required property var settings
    required property string label

    property string value: ""

    width: parent ? parent.width : 360
    implicitHeight: Math.max(labelText.implicitHeight, valueText.implicitHeight) + 18
    height: implicitHeight

    Text {
        id: labelText

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(170, parent.width * 0.4)

        textFormat: Text.PlainText
        text: root.label
        elide: Text.ElideRight

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Text {
        id: valueText

        anchors.left: labelText.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        textFormat: Text.PlainText
        text: root.value !== "" ? root.value : "Unavailable"
        wrapMode: Text.Wrap

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 11
        font.weight: Font.Medium
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        height: 1
        color: root.settings.popupColors.common.surfaceContainerHigh
    }
}
