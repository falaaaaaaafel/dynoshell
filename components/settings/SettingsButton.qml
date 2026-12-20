import QtQuick
import "../layout"

// Pill button for settings actions. `danger` tints it with the error colour;
// `icon` (optional, a Settings icon name) shows before the words.
Rectangle {
    id: root

    required property var settings
    required property string label

    property bool danger: false
    property bool prominent: false
    property string icon: ""

    signal clicked()

    implicitWidth: labelText.implicitWidth + 28 + (buttonIcon.visible ? buttonIcon.width + 6 : 0)
    implicitHeight: 34

    radius: height / 2

    color:
        hover.hovered
        ? root.settings.popupColors.common.hover
        : root.prominent
          ? root.settings.popupColors.common.accentContainer
          : root.settings.popupColors.common.surfaceContainerHigh

    opacity: root.enabled ? 1 : 0.45

    AdaptiveIcon {
        id: buttonIcon

        anchors.verticalCenter: parent.verticalCenter
        x: (parent.width - labelText.implicitWidth - width - 6) / 2

        width: 14
        height: 14
        visible: root.icon !== ""

        settings: root.settings
        source: visible ? root.settings.settingsIconSource(root.icon) : ""
        tintColor: labelText.color
    }

    Text {
        textFormat: Text.PlainText
        id: labelText

        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: buttonIcon.visible ? undefined : parent.horizontalCenter
        x: buttonIcon.visible ? buttonIcon.x + buttonIcon.width + 6 : 0

        text: root.label

        color:
            root.danger
            ? root.settings.popupColors.common.error
            : root.prominent
              ? root.settings.popupColors.common.textOnAccentContainer
              : root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 11
        font.weight: Font.Medium
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        enabled: root.enabled

        onTapped: root.clicked()
    }
}
