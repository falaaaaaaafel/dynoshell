
import QtQuick
import "PaletteCatalog.js" as PaletteCatalog

QtObject {
    id: root

    // =========================================
    // THEME CONFIGURATION
    // =========================================

    property string themeId: "pixel-blue"

    property string appearanceMode: "dark"

    // =========================================
    // PALETTE RESOLUTION
    // =========================================

    readonly property var palette:
        PaletteCatalog.getPalette(
            themeId,
            appearanceMode
        )

    // =========================================
    // NEUTRAL SURFACES
    // =========================================

    readonly property color background:
        palette.background

    readonly property color surface:
        palette.surface

    readonly property color surfaceContainer:
        palette.surfaceContainer

    readonly property color surfaceContainerHigh:
        palette.surfaceContainerHigh

    readonly property color surfaceOutline:
        palette.surfaceOutline

    readonly property color surfaceOutlineVariant:
        palette.surfaceOutlineVariant

    readonly property color scrim:
        palette.scrim

    // =========================================
    // FOREGROUND
    // =========================================

    readonly property color textOnSurface:
        palette.textOnSurface

    readonly property color textOnSurfaceVariant:
        palette.textOnSurfaceVariant

    // =========================================
    // ACCENT COLORS
    // =========================================

    readonly property color primary:
        palette.primary

    readonly property color textOnPrimary:
        palette.textOnPrimary

    readonly property color primaryContainer:
        palette.primaryContainer

    readonly property color textOnPrimaryContainer:
        palette.textOnPrimaryContainer

    readonly property color selectedContainer:
        palette.selectedContainer

    readonly property color textOnSelectedContainer:
        palette.textOnSelectedContainer

    // =========================================
    // INTERACTION STATES
    // =========================================

    readonly property color hoverContainer:
        palette.hoverContainer

    readonly property color pressedContainer:
        palette.pressedContainer

    // =========================================
    // SEMANTIC COLORS
    // =========================================

    readonly property color success:
        palette.success

    readonly property color textOnSuccess:
        palette.textOnSuccess

    readonly property color warning:
        palette.warning

    readonly property color textOnWarning:
        palette.textOnWarning

    readonly property color error:
        palette.error

    readonly property color textOnError:
        palette.textOnError
}
