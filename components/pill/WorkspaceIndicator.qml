import QtQuick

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
    readonly property real capsuleHeight: Math.round(root.settings.moduleHeight * 0.62)

    visible: root.shown

    implicitWidth: root.shown ? row.implicitWidth + root.settings.moduleItemPadding * 2 : 0
    implicitHeight: root.settings.moduleHeight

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

                width: entry.active ? Math.max(root.capsuleHeight, label.implicitWidth + 12) : root.dotSize + 6
                height: root.settings.moduleHeight

                Behavior on width {
                    enabled: root.settings.motion.global.motionEnabled

                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }

                Rectangle {
                    anchors.centerIn: parent

                    width: entry.active ? parent.width : root.dotSize
                    height: entry.active ? root.capsuleHeight : root.dotSize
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

                Text {
                    id: label

                    anchors.centerIn: parent
                    visible: entry.active

                    textFormat: Text.PlainText
                    text: String(entry.modelData.label)

                    color: root.settings.popupColors.common.textOnAccent
                    font.family: root.settings.fontFamily
                    font.pixelSize: Math.round(root.capsuleHeight * 0.62)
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
