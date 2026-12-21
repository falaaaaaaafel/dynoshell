
import QtQuick
import QtQuick.Effects

Item {
    id: root

    required property var settings

    property url source: ""

    property color tintColor:
        settings.textOnSurfaceColor

    property bool tintEnabled: true
    property bool asynchronous: true
    property bool cache: true

    property int fillMode: Image.PreserveAspectFit

    property size sourceSize: Qt.size(
        Math.max(1, Math.ceil(width * 2)),
        Math.max(1, Math.ceil(height * 2))
    )

    readonly property alias status: iconImage.status

    Image {
        id: iconImage

        anchors.fill: parent

        source: root.source

        sourceSize: root.sourceSize

        fillMode: root.fillMode

        asynchronous: root.asynchronous
        cache: root.cache
        smooth: true

        // Only on tintEnabled, never on the image's status: a display
        // scale change makes Qt reload every image at the new sharpness
        // while it walks the window's items, and an effect switched off by
        // that reload was deleted in the middle of the walk and crashed
        // Quickshell (R48 crash report).
        layer.enabled: root.tintEnabled

        layer.effect: MultiEffect {
            // MultiEffect colorization keeps the source luminance, so a dark
            // glyph tinted with a light colour came out dim. Normalise the
            // glyph to white first; the result is then exactly tintColor
            // for dark and light icon variants alike.
            brightness: 1.0

            colorization: 1.0

            colorizationColor: root.tintColor

            autoPaddingEnabled: false
        }
    }
}
