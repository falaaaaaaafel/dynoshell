import QtQuick

// A password box with a Show / Hide switch. Enter sends the text with
// `submitted`; the text stays in this field only, never in a setting.
Column {
    id: root

    required property var settings

    property string placeholder: "Password"

    // A sentence shown under the box (empty: nothing).
    property string problem: ""

    readonly property alias text: input.text
    readonly property alias revealed: reveal.checked

    signal submitted(string password)

    width: parent ? parent.width : 360
    spacing: 6

    // A box that has just appeared is ready to type into.
    onVisibleChanged: if (visible) input.forceActiveFocus()

    function clear() {
        input.text = ""
        reveal.checked = false
    }

    function focusInput() {
        input.forceActiveFocus()
    }

    Rectangle {
        width: parent.width
        height: 34
        radius: 10

        color: root.settings.popupColors.common.surfaceContainerHigh

        border.width: input.activeFocus ? 1 : 0
        border.color: root.settings.popupColors.common.accentContainer

        TextInput {
            id: input

            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: revealLabel.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            echoMode: reveal.checked ? TextInput.Normal : TextInput.Password
            passwordCharacter: "\u2022"
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            maximumLength: 128
            clip: true
            selectByMouse: true

            color: root.settings.popupColors.common.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(12)

            onAccepted: root.submitted(text)

            Text {
                textFormat: Text.PlainText
                visible: input.text.length === 0 && !input.activeFocus

                text: root.placeholder

                color: root.settings.popupColors.common.secondaryText
                font: input.font
            }
        }

        Text {
            id: revealLabel

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter

            textFormat: Text.PlainText
            text: reveal.checked ? "Hide" : "Show"

            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: Font.Medium

            TapHandler {
                id: reveal

                property bool checked: false

                onTapped: checked = !checked
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }
        }
    }

    Text {
        width: parent.width
        visible: root.problem !== ""

        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.problem

        color: root.settings.popupColors.common.error
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }
}
