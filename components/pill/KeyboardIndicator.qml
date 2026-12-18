import QtQuick

Item {
    id: root

    required property var settings
    required property var inputManager

    property bool active: false

    signal activated(string moduleId)

    readonly property string layoutCode:
        inputManager.keyboardLayoutCode

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    width: implicitWidth
    height: implicitHeight

    ModuleButton {
        id: button

        settings: root.settings

        active: root.active

        moduleId: "input-keyboard"

        imageSource: root.settings.keyboardIconSource

        label: root.layoutCode

        onActivated: (requestedId) =>
            root.activated(requestedId)
    }

    // Left click opens the Input popup (see ModuleButton). Right or middle
    // click cycles to the next configured keyboard layout without opening it.
    TapHandler {
        acceptedButtons: Qt.RightButton | Qt.MiddleButton

        enabled: root.inputManager.configuredLayouts.length > 1

        onTapped: root.inputManager.switchToNextLayout()
    }
}