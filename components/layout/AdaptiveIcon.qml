
import QtQuick
import QtQuick.Effects

Item {
    id: root

    required property var settings

    property url source: ""

    property color tintColor:
        settings.onSurfaceColor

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

        layer.enabled:
            root.tintEnabled
            && status === Image.Ready

        layer.effect: MultiEffect {
            colorization: 1.0

            colorizationColor: root.tintColor

            autoPaddingEnabled: false
        }
    }
}
