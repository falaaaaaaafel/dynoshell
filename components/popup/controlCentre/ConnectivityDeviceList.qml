
import QtQuick
import ".."

Item {
    id: root

    required property var settings
    required property var controller
    required property var entries
    required property bool isWifi

    // =================================
    // LIST CONFIGURATION
    // =================================

    readonly property int entryCount:
        root.entries ? root.entries.length : 0

    readonly property int rowHeight:
        root.settings.controlCentreDeviceRowHeight

    readonly property int rowSpacing:
        root.settings.controlCentreDeviceRowSpacing

    readonly property int visibleRowCount:
        Math.max(
            1,
            root.settings.controlCentreDeviceVisibleCount
        )

    readonly property real emptyStateHeight:
        root.settings.controlCentreDeviceEmptyStateHeight

    // =================================
    // CONTENT GEOMETRY
    // =================================

    readonly property real rowsContentHeight:
        root.entryCount * root.rowHeight
        + Math.max(0, root.entryCount - 1) * root.rowSpacing

    readonly property real maximumViewportHeight:
        root.visibleRowCount * root.rowHeight
        + Math.max(0, root.visibleRowCount - 1) * root.rowSpacing

    readonly property real contentExtent:
        root.entryCount > 0
        ? root.rowsContentHeight
        : root.emptyStateHeight

    implicitHeight:
        Math.min(
            root.contentExtent,
            root.maximumViewportHeight
        )

    height: implicitHeight

    // =================================
    // SCROLL VIEW
    // =================================

    Flickable {
        id: listViewport

        layer.enabled: listViewportEdgeMask.active
        layer.effect: listViewportEdgeMask.effect

        anchors.fill: parent

        clip: true

        contentWidth: width

        contentHeight:
            root.entryCount > 0
            ? listColumn.implicitHeight
            : root.emptyStateHeight

        boundsBehavior: Flickable.StopAtBounds

        flickableDirection: Flickable.VerticalFlick

        Column {
            id: listColumn

            width: listViewport.width

            spacing: root.rowSpacing

            Repeater {
                model: root.entries || []

                delegate: ConnectivityDeviceRow {
                    controller: root.controller

                    width: listColumn.width
                }
            }
        }
    }

    // =================================
    // EMPTY STATE
    // =================================

    Text {
        textFormat: Text.PlainText
        anchors.fill: parent

        visible: root.entryCount === 0

        text:
            root.isWifi
            ? "No networks found. Try scanning."
            : "No Bluetooth devices found."

        color:
            root.settings.popupColors.controlCentre.secondaryText

        font.family:
            root.settings.fontFamily

        font.pixelSize: 11

        horizontalAlignment:
            Text.AlignHCenter

        verticalAlignment:
            Text.AlignVCenter
    }

    // =================================
    // EDGE FADE
    // =================================

    // Alpha mask (R57): dissolves into any background, unlike the old
    // painted strips of one surface colour.
    ScrollEdgeMask {
        id: listViewportEdgeMask

        view: listViewport
        fadeSize: root.settings.controlCentreDeviceEdgeFadeSize
        strength: root.settings.controlCentreDeviceEdgeFadeStrength
    }
}
