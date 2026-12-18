import QtQuick

Item {
    id: root

    property var targetView: null

    required property color surfaceColor

    property real fadeSize: 36
    property real strength: 0.96

    property bool horizontal: false

    enabled: false

    readonly property bool hasScrollableContent:
        targetView !== null
        && (
            horizontal
            ? canScrollHorizontally
            : canScrollVertically
        )

    visible:
        hasScrollableContent
    z: 30

    readonly property color strongColor:
        Qt.rgba(
            surfaceColor.r,
            surfaceColor.g,
            surfaceColor.b,
            strength
        )

    readonly property color softColor:
        Qt.rgba(
            surfaceColor.r,
            surfaceColor.g,
            surfaceColor.b,
            strength * 0.65
        )

    readonly property color clearColor:
        Qt.rgba(
            surfaceColor.r,
            surfaceColor.g,
            surfaceColor.b,
            0
        )

    readonly property bool canScrollVertically:
        targetView
        && targetView.contentHeight > targetView.height + 1

    readonly property bool canScrollHorizontally:
        targetView
        && targetView.contentWidth > targetView.width + 1

    // TOP
    Rectangle {
        visible:
            !root.horizontal
            && root.canScrollVertically
           && !root.targetView.atYBeginning

        x: 0
        y: 0

        width: parent.width
        height: Math.min(root.fadeSize, parent.height)

        gradient: Gradient {
            orientation: Gradient.Vertical

            GradientStop {
                position: 0
                color: root.strongColor
            }

            GradientStop {
                position: 0.45
                color: root.softColor
            }

            GradientStop {
                position: 1
                color: root.clearColor
            }
        }
    }

    // BOTTOM
    Rectangle {
        visible:
            !root.horizontal
            && root.canScrollVertically
            && !root.targetView.atYEnd

        x: 0
        y: parent.height - height

        width: parent.width
        height: Math.min(root.fadeSize, parent.height)

        gradient: Gradient {
            orientation: Gradient.Vertical

            GradientStop {
                position: 0
                color: root.clearColor
            }

            GradientStop {
                position: 0.55
                color: root.softColor
            }

            GradientStop {
                position: 1
                color: root.strongColor
            }
        }
    }

    // LEFT
    Rectangle {
        visible:
            root.horizontal
            && root.canScrollHorizontally
            && root.targetView.contentX > 1

        x: 0
        y: 0

        width: Math.min(root.fadeSize, parent.width)
        height: parent.height

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: root.strongColor
            }

            GradientStop {
                position: 0.45
                color: root.softColor
            }

            GradientStop {
                position: 1
                color: root.clearColor
            }
        }
    }

    // RIGHT
    Rectangle {
        visible:
            root.horizontal
            && root.canScrollHorizontally
            && root.targetView.contentX
                + root.targetView.width
                < root.targetView.contentWidth - 1

        x: parent.width - width
        y: 0

        width: Math.min(root.fadeSize, parent.width)
        height: parent.height

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: root.clearColor
            }

            GradientStop {
                position: 0.55
                color: root.softColor
            }

            GradientStop {
                position: 1
                color: root.strongColor
            }
        }
    }
}