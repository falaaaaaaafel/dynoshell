import QtQuick

// A heading that starts a group of settings on a page.
Item {
    id: root

    required property var settings
    required property string heading

    property string description: ""

    width: parent ? parent.width : 360
    implicitHeight: label.y + label.implicitHeight
        + (note.visible ? note.implicitHeight + 4 : 0)
        + 2
    height: implicitHeight

    Text {
        id: label

        y: 12
        width: parent.width

        textFormat: Text.PlainText
        text: root.heading

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 13
        font.weight: Font.Bold
        elide: Text.ElideRight
    }

    Text {
        id: note

        y: label.y + label.implicitHeight + 4
        width: parent.width

        visible: root.description !== ""
        textFormat: Text.PlainText
        text: root.description
        wrapMode: Text.WordWrap

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }
}
