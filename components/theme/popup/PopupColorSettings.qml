import QtQuick
import "PopupPalette.js" as PopupPalette

QtObject {
    id: root

    required property string themeId
    required property string appearanceMode
    required property color sharedSurfaceColor

    // =================================
    // RESOLVED PALETTE
    // =================================

    readonly property var resolvedPalette:
    PopupPalette.getPopupPalette(
        root.themeId,
        root.appearanceMode,
        root.sharedSurfaceColor
    )

    // =================================
    // SHARED COLORS
    // =================================

    readonly property var common:
        resolvedPalette.common

    // =================================
    // POPUP MODULES
    // =================================

    readonly property var calendar:
        resolvedPalette.calendar

    readonly property var weather:
        resolvedPalette.weather

    readonly property var power:
        resolvedPalette.power

    readonly property var input:
        resolvedPalette.input

    readonly property var controlCentre:
        resolvedPalette.controlCentre
}