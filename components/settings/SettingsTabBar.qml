import QtQuick

import "../theme/ColorMath.js" as ColorMath
import "../popup"

// The tabs of a Settings page, as one rounded segmented row centred under the
// page title. It scrolls sideways when the tabs are wider than the page.
Item {
    id: root

    required property var settings

    // [{ id, label }]
    property var tabs: []
    property string current: ""

    signal picked(string id)

    // Drawn from the bar's own colour: the shared hover colour is almost the
    // same as this bar in many themes, so it did not show.
    // Same result as ColorMath.hoverOn(), for any colour value.
    readonly property color inkColor: root.settings.popupColors.common.text
    readonly property color hoverColor: Qt.tint(
        root.settings.popupColors.common.surfaceContainerHigh,
        Qt.rgba(root.inkColor.r, root.inkColor.g, root.inkColor.b, ColorMath.HOVER_TINT))

    implicitHeight: 34

    Flickable {
        id: flick

        anchors.fill: parent

        contentWidth: track.width
        contentHeight: height
        interactive: contentWidth > width
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        // Dissolves at the side with more tabs (R58).
        layer.enabled: tabEdgeMask.active
        layer.effect: tabEdgeMask.effect

        Rectangle {
            id: track

            x: Math.max(0, (flick.width - width) / 2)
            height: flick.height
            width: row.implicitWidth + 8

            radius: height / 2
            color: root.settings.popupColors.common.surfaceContainerHigh

            Row {
                id: row

                x: 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                    model: root.tabs

                    Rectangle {
                        id: tab

                        required property var modelData
                        required property int index

                        readonly property bool selected: modelData.id === root.current
                        // Read by the Settings tests and search.
                        readonly property string label: modelData.label

                        width: name.implicitWidth + 28
                        height: track.height - 8
                        radius: height / 2

                        color: tab.selected
                            ? root.settings.popupColors.common.accentContainer
                            // Fades from a clear copy of the hover colour, not from
                            // transparent black (that dipped darker on the way).
                            : tabHover.hovered ? root.hoverColor
                            : Qt.rgba(root.hoverColor.r, root.hoverColor.g, root.hoverColor.b, 0)

                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }

                        Text {
                            id: name

                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: tab.modelData.label

                            color: tab.selected
                                ? root.settings.popupColors.common.textOnAccentContainer
                                : root.settings.popupColors.common.text

                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.textSize(11)
                            font.weight: tab.selected ? Font.DemiBold : Font.Normal
                        }

                        HoverHandler {
                            id: tabHover
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.picked(tab.modelData.id)
                        }
                    }
                }
            }
        }
    }

    ScrollEdgeMask {
        id: tabEdgeMask

        view: flick
        horizontal: true
        fadeSize: 28
        strength: root.settings.inputPopupEdgeFadeStrength
    }
}
