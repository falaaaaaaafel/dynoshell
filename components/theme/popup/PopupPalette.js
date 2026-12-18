
.pragma library

.import "../PaletteCatalog.js" as PaletteCatalog
.import "../ColorMath.js" as ColorMath

// ========================================
// POPUP PALETTE
// Adaptive concentric color system
// ========================================

// Centralized accent tint intensity.
// Dark mode: visible warm accent surfaces.
// Light mode: subtle adaptive accent surfaces.

var toneConfig = {
    dark: {
        surface: 0.08,
        container: 0.12,
        elevated: 0.12,
        hover: 0.10,
        pressed: 0.10
    },

    light: {
        surface: 0.015,
        container: 0.025,
        elevated: 0.03,
        hover: 0.025,
        pressed: 0.03
    }
}

function getPopupPalette(
    themeId,
    appearanceMode,
    sharedSurfaceColor
) {
    var mode = appearanceMode === "light"
        ? "light"
        : "dark"

    var base = PaletteCatalog.getPalette(
        themeId,
        mode
    )

    var tones = toneConfig[mode]

    // =================================
    // ADAPTIVE POPUP SURFACES
    // =================================

    var popupSurface = ColorMath.blend(
        base.surface,
        base.primary,
        tones.surface
    )

    var popupContainer = ColorMath.blend(
        base.surfaceContainer,
        base.primary,
        tones.container
    )

    var popupContainerHigh = ColorMath.blend(
        base.surfaceContainerHigh,
        base.primary,
        tones.elevated
    )

    var popupHover = ColorMath.blend(
        base.hoverContainer,
        base.primary,
        tones.hover
    )

    var popupPressed = ColorMath.blend(
        base.pressedContainer,
        base.primary,
        tones.pressed
    )

    // =================================
    // SHARED SEMANTIC COLORS
    // =================================

    return {
        common: {
            background: base.background,
            scrim: base.scrim,
            mediaMask: base.mediaMask,

            surface: popupSurface,
            surfaceContainer: popupContainer,
            surfaceContainerHigh: popupContainerHigh,

            outline: base.surfaceOutline,
            outlineVariant: base.surfaceOutlineVariant,

            text: base.onSurface,
            secondaryText: base.onSurfaceVariant,

            accent: base.primary,
            onAccent: base.onPrimary,

            accentContainer: base.primaryContainer,
            onAccentContainer: base.onPrimaryContainer,

            selected: base.selectedContainer,
            onSelected: base.onSelectedContainer,

            hover: popupHover,
            pressed: popupPressed,

            success: base.success,
            onSuccess: base.onSuccess,

            warning: base.warning,
            onWarning: base.onWarning,

            error: base.error,
            onError: base.onError
        },

        // =================================
        // CALENDAR
        // =================================

        calendar: {
            surface: popupContainer,
            text: base.onSurface,
            secondaryText: base.onSurfaceVariant,

            accent: base.primary,

            selection: base.selectedContainer,
            selectedText: base.onSelectedContainer,

            today: popupHover
        },

        // =================================
        // WEATHER
        // =================================

        weather: {
            surface: popupContainer,
            text: base.onSurface,
            secondaryText: base.onSurfaceVariant,

            accent: base.primary,
            icon: base.primary,

            conditionCard: popupContainerHigh
        },

        // =================================
        // POWER MANAGEMENT
        // =================================

        power: {
            surface: popupContainer,

            text: base.onSurface,
            secondaryText: base.onSurfaceVariant,

            accent: base.primary,

            card: popupContainerHigh,
            cardHover: popupHover,

            // Active card uses the theme accent.
            selectedCard: base.primary,
            selectedContent: base.onPrimary,

            progressTrack: base.surfaceOutlineVariant
        },

        // =================================
        // INPUT & KEYBOARD
        // =================================

        input: {
            surface: popupSurface,

            // Edge fade follows the actual Island surface.
            edgeFadeSurface: sharedSurfaceColor,

            card: popupContainer,

            text: base.onSurface,
            secondaryText: base.onSurfaceVariant,

            accent: base.primary,

            hover: popupHover,
            selected: base.selectedContainer,

            outline: base.surfaceOutlineVariant
        },

        // =================================
        // CONTROL CENTRE
        // =================================

        controlCentre: {
            card: popupContainer,
            elevated: popupContainerHigh,

            text: base.onSurface,
            secondaryText: base.onSurfaceVariant,

            accent: base.primary,
            outline: base.surfaceOutlineVariant,

            mediaControl: base.onSurface,
            mediaProgress: base.primary,
            mediaProgressTrack: base.surfaceOutlineVariant
        }
    }
}
