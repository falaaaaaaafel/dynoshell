import QtQuick
import "../layout"

// Workspaces that hold a window, between the OS logo and the clock: the
// focused one as its number in a small capsule, the others as dots. A click
// switches to that workspace. Hidden (and no space) with fewer than two.
Item {
    id: root

    required property var settings

    // WorkspaceManager.items: [{ id, label, active }].
    property var items: []
    property bool shown: false

    signal workspaceRequested(int workspaceId)

    readonly property real dotSize: 6

    // Height of the row it sits in: the open module, or the workspace pill.
    property real rowHeight: root.settings.moduleHeight

    // The number keeps its size (it used to be half of a 62 % capsule); the
    // capsule around it is smaller and fits the digits more closely.
    readonly property int numberPixelSize: Math.round(root.settings.moduleHeight * 0.62 * 0.5)
    readonly property real capsuleBase: Math.round(root.settings.moduleHeight * 0.5)

    // Ink height of the digits at that size.
    FontMetrics {
        id: digitMetrics
        font.family: root.settings.fontFamily
        font.pixelSize: root.numberPixelSize
        font.weight: Font.DemiBold
    }

    readonly property int inkHeight: Math.round(digitMetrics.tightBoundingRect("0123456789").height)

    // A capsule whose height differs from the ink height by an even number
    // of pixels, so the digits sit exactly in the middle (an odd difference
    // leaves them half a pixel high or low after rounding).
    readonly property real capsuleHeight: root.evenFit(root.capsuleBase, root.inkHeight)

    function evenFit(size, ink) {
        const s = Math.round(size)
        return ((s - ink) % 2 + 2) % 2 === 0 ? s : s + 1
    }

    visible: root.shown

    implicitWidth: root.shown ? row.implicitWidth + root.settings.moduleItemPadding * 2 : 0
    implicitHeight: root.rowHeight

    width: implicitWidth
    height: implicitHeight

    readonly property alias row: row

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 5

        Repeater {
            model: root.items

            Item {
                id: entry

                required property var modelData

                readonly property bool active: entry.modelData.active === true
                readonly property bool hovered: hover.hovered

                width: entry.active
                    ? root.evenFit(Math.max(entry.capsuleHeight, label.inkRect.width + 12), Math.round(label.inkRect.width))
                    : root.dotSize + 6
                height: root.rowHeight

                Behavior on width {
                    enabled: root.settings.motion.global.motionEnabled

                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }

                // This number's own ink decides the parity (digits differ).
                readonly property real capsuleHeight:
                    root.evenFit(root.capsuleBase, Math.round(label.inkRect.height))

                Rectangle {
                    id: capsule

                    anchors.centerIn: parent

                    width: entry.active ? parent.width : root.dotSize
                    height: entry.active ? entry.capsuleHeight : root.dotSize
                    radius: height / 2

                    color: entry.active
                        ? root.settings.pillColors.activeColor
                        : root.settings.pillColors.moduleIconColor
                    opacity: entry.active ? 1 : (entry.hovered ? 0.9 : 0.45)

                    Behavior on opacity {
                        enabled: root.settings.motion.global.motionEnabled
                        NumberAnimation { duration: 140 }
                    }
                }

                CentredGlyphText {
                    id: label

                    // Centred on the capsule (the entry is as tall as the module).
                    anchors.fill: capsule

                    visible: entry.active

                    text: String(entry.modelData.label)

                    color: root.settings.popupColors.common.textOnAccent
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.numberPixelSize
                    font.weight: Font.DemiBold
                }

                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    onTapped: if (!entry.active) root.workspaceRequested(entry.modelData.id)
                }
            }
        }
    }
}
