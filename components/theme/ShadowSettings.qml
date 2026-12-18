import QtQuick

QtObject {
    id: root

    required property var preferences

    readonly property bool enabled:
        preferences.shadowEnabled

    readonly property color baseColor:
        preferences.shadowColor

    readonly property color color:
        Qt.rgba(
            baseColor.r,
            baseColor.g,
            baseColor.b,
            Math.max(
                0,
                Math.min(1, preferences.shadowOpacity)
            )
        )

    readonly property real blur:
        preferences.shadowBlur

    readonly property real spread:
        preferences.shadowSpread

    readonly property real offsetX:
        preferences.shadowOffsetX

    readonly property real offsetY:
        preferences.shadowOffsetY
}