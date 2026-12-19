import QtQuick

// Single-line text preference. The value is committed on Enter or when the
// field loses focus (not per keystroke), so dependent services refresh once.
Item {
    id: root

    required property var settings
    required property string title
    required property string value

    property string description: ""
    property string placeholder: ""
    property int maximumLength: 64

    signal valueEdited(string nextValue)

    width: parent ? parent.width : 360
    height: 28 + (descriptionText.visible ? descriptionText.implicitHeight + 4 : 0) + 38

    Text {
        textFormat: Text.PlainText
        id: titleText

        text: root.title

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Text {
        textFormat: Text.PlainText
        id: descriptionText

        anchors.top: titleText.bottom
        anchors.topMargin: 4

        width: parent.width

        visible: root.description.length > 0
        text: root.description

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10

        wrapMode: Text.WordWrap
    }

    Rectangle {
        anchors.bottom: parent.bottom

        width: parent.width
        height: 34

        radius: 10

        color: root.settings.popupColors.common.surfaceContainerHigh

        border.width: input.activeFocus ? 1 : 0
        border.color: root.settings.popupColors.common.accentContainer

        TextInput {
            id: input

            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12

            verticalAlignment: TextInput.AlignVCenter

            text: root.value
            maximumLength: root.maximumLength
            clip: true
            selectByMouse: true

            color: root.settings.popupColors.common.text
            font.family: root.settings.fontFamily
            font.pixelSize: 12

            function commit() {
                const next = text.trim()

                if (next !== root.value)
                    root.valueEdited(next)
            }

            onEditingFinished: commit()

            // Typing breaks the declarative binding; re-sync when the
            // stored value changes from elsewhere (reset, import).
            Connections {
                target: root

                function onValueChanged() {
                    if (input.text !== root.value)
                        input.text = root.value
                }
            }

            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text.length === 0 && !input.activeFocus

                text: root.placeholder

                color: root.settings.popupColors.common.secondaryText
                font: input.font
            }
        }
    }
}
