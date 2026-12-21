
import QtQuick
import "../../layout"

Item {
    id: root

    // =================================
    // REQUIRED SETTINGS
    // =================================

    required property var settings

    property real sharedSurfaceRadius:
        settings.controlCentreRadius

    // =================================
    // CARD DATA
    // =================================

    property string title: ""
    property string statusText: ""

    property url iconSource: ""
    // Drawn while the radio is off.
    property url offIconSource: ""

    property bool available: false
    property bool radioEnabled: false
    property bool connected: false
    property bool selected: false

    signal activated()

    // =================================
    // GEOMETRY
    // =================================

    implicitWidth: Math.max(
        0,
        (
            settings.controlCentreWidth
            - settings.controlCentrePadding * 2
            - settings.controlCentreCardSpacing
        ) / 2
    )
    implicitHeight: settings.controlCentreConnectivityHeight

    // Radius derived from the existing
    // Control Centre geometry tokens.
    readonly property real cardRadius:
        settings.popupContentRadius(
            root.sharedSurfaceRadius,
            settings.controlCentrePadding,
            0,
            width,
            height
        )

    // =================================
    // VISUAL STATES
    // =================================

    readonly property color currentCardColor:
        pointerTap.pressed
        ? settings.popupColors.common.pressed
        : pointerHover.hovered
            ? settings.popupColors.controlCentre.card
            : settings.popupColors.controlCentre.elevated

    readonly property color currentIconColor:
        radioEnabled
        ? settings.popupColors.controlCentre.accent
        : settings.popupColors.controlCentre.secondaryText

    readonly property color currentStatusColor:
        connected
        ? settings.popupColors.common.success
        : radioEnabled
            ? settings.popupColors.controlCentre.accent
            : settings.popupColors.common.outline

    // =================================
    // CARD SURFACE
    // =================================

    Rectangle {
        id: cardSurface

        anchors.fill: parent

        radius: root.cardRadius

        color: root.currentCardColor

        antialiasing: true

        border.width:
            root.selected
            ? 1
            : root.settings.surfaceOutlineEnabled
                ? root.settings.surfaceOutlineWidth
                : 0

        border.color:
            root.selected
            ? root.settings.popupColors.controlCentre.accent
            : root.settings.popupColors.controlCentre.outline

        // =================================
        // CARD CONTENT
        // =================================

        Column {
            id: content

            anchors.fill: parent

            anchors.margins:
                root.settings.controlCentrePadding

            spacing:
                root.settings.controlCentreMediaInfoSpacing

            // =================================
            // TITLE AND ICON
            // =================================

            Row {
                width: parent.width

                height:
                    root.settings.controlCentreLargeIconSize

                spacing:
                    root.settings.controlCentreCardSpacing

                SwapIcon {
                    id: connectivityIcon

                    settings: root.settings

                    width:
                        root.settings.controlCentreLargeIconSize

                    height: width

                    icon:
                        root.radioEnabled || String(root.offIconSource) === ""
                        ? root.iconSource
                        : root.offIconSource

                    tintColor: root.currentIconColor

                    fillMode: Image.PreserveAspectFit
                }

                Text {
                    textFormat: Text.PlainText
                    width: Math.max(
                        0,
                        parent.width
                            - connectivityIcon.width
                            - parent.spacing
                    )

                    height: parent.height

                    text: root.title

                    color: root.settings.popupColors.controlCentre.text

                    font.family: root.settings.fontFamily
                    font.pixelSize:
                        root.settings.controlCentreMediaTitleFontSize

                    font.weight: Font.Medium

                    verticalAlignment: Text.AlignVCenter

                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            // =================================
            // CONNECTION STATUS
            // =================================

            Row {
                width: parent.width
                height: 10

                spacing: 6

                Rectangle {
                    width: 7
                    height: 7

                    radius: width / 2

                    anchors.verticalCenter: parent.verticalCenter

                    color: root.currentStatusColor
                }

                Text {
                    textFormat: Text.PlainText
                    width: Math.max(
                        0,
                        parent.width - 13
                    )

                    height: parent.height

                    text: {
                        if (!root.available)
                            return "Unavailable"

                        if (!root.radioEnabled)
                            return "Off"

                        if (root.connected)
                            return "Connected"

                        return "Not connected"
                    }

                    color: root.settings.popupColors.controlCentre.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize:
                        root.settings.controlCentreMediaAlbumFontSize

                    verticalAlignment: Text.AlignVCenter

                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            // =================================
            // CONNECTION NAME
            // =================================

            Text {
                textFormat: Text.PlainText
                width: parent.width

                text:
                    root.available
                    && root.radioEnabled
                    && root.statusText.length > 0
                    ? root.statusText
                    : ""

                color:
                    root.settings.popupColors.controlCentre.text

                font.family: root.settings.fontFamily

                font.pixelSize:
                    root.settings.controlCentreMediaArtistFontSize

                elide: Text.ElideRight

                maximumLineCount: 1
            }
        }
    
        TapHandler {
            id: pointerTap

            acceptedButtons: Qt.LeftButton

            onTapped:
                root.activated()
        }
    
    }
    
    // =================================
    // INTERACTION
    // =================================

    HoverHandler {
        id: pointerHover

        cursorShape: Qt.PointingHandCursor
    }
}
