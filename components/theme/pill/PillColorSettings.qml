import QtQuick
import "PillPalette.js" as PillPalette

QtObject {
    id: root

    required property string themeId
    required property string appearanceMode

    readonly property var resolvedPalette:
        PillPalette.getPillPalette(
            root.themeId,
            root.appearanceMode
        )

    // Base / clear surface
    readonly property color clearSurfaceColor:
        resolvedPalette.clearSurfaceColor

    // Module content
    readonly property color moduleIconColor:
        resolvedPalette.moduleIconColor

    readonly property color moduleLabelColor:
        resolvedPalette.moduleLabelColor

    // Clock and date
    readonly property color moduleClockColor:
        resolvedPalette.moduleClockColor

    readonly property color moduleSecondaryColor:
        resolvedPalette.moduleSecondaryColor

    // Interaction
    readonly property color activeColor:
    resolvedPalette.activeColor
}