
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

    readonly property var availableThemes:
        PaletteCatalog.getThemeList()

    readonly property bool validTheme:
        PaletteCatalog.isValidTheme(themeId)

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

    readonly property color onSurface:
        palette.onSurface

    readonly property color onSurfaceVariant:
        palette.onSurfaceVariant

    // =========================================
    // ACCENT COLORS
    // =========================================

    readonly property color primary:
        palette.primary

    readonly property color onPrimary:
        palette.onPrimary

    readonly property color primaryContainer:
        palette.primaryContainer

    readonly property color onPrimaryContainer:
        palette.onPrimaryContainer

    readonly property color selectedContainer:
        palette.selectedContainer

    readonly property color onSelectedContainer:
        palette.onSelectedContainer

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

    readonly property color onSuccess:
        palette.onSuccess

    readonly property color warning:
        palette.warning

    readonly property color onWarning:
        palette.onWarning

    readonly property color error:
        palette.error

    readonly property color onError:
        palette.onError

    Component.onCompleted: {
        console.log(
            "[ColorManager] Initialized"
        )

        console.log(
            "[ColorManager] Theme:",
            themeId
        )

        console.log(
            "[ColorManager] Appearance:",
            appearanceMode
        )
    }

    onThemeIdChanged: {
        console.log(
            "[ColorManager] Theme changed:",
            themeId
        )
    }

    onAppearanceModeChanged: {
        console.log(
            "[ColorManager] Appearance changed:",
            appearanceMode
        )
    }
}
