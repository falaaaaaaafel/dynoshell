import QtQuick

Item {
    id: root

    signal activated()

    readonly property bool pointerHovered:
        logoHover.hovered

    required property var settings

    implicitWidth: settings.logoSize
    implicitHeight: settings.pillHeight

    Image {
        anchors.centerIn: parent

        source: root.settings.resolvedOsLogoSource

        width: root.settings.logoSize
        height: root.settings.logoSize

        sourceSize.width: width * 2
        sourceSize.height: height * 2

        fillMode: Image.PreserveAspectFit
        cache: true
    }

    HoverHandler {
        id: logoHover

        blocking: false

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton

        gesturePolicy:
            TapHandler.ReleaseWithinBounds

        onTapped:
            root.activated()
    }
}
