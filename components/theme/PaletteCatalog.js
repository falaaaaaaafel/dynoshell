
.pragma library

// =========================================
// UNIVERSAL COLOR PALETTE CATALOG
// =========================================

// Neutral surfaces and semantic status colors.
// Shared by all accent themes for consistency.

var basePalettes = {
    dark: {
        background: "#000000",

        surface: "#030303",
        surfaceContainer: "#080808",
        surfaceContainerHigh: "#111111",

        surfaceOutline: "#343434",
        surfaceOutlineVariant: "#202020",

        textOnSurface: "#F5F5F5",
        textOnSurfaceVariant: "#B6B6B6",

        hoverContainer: "#151515",
        pressedContainer: "#202020",

        scrim: "#000000",

        success: "#8BD5A8",
        textOnSuccess: "#0A2B1C",

        warning: "#F3C66D",
        textOnWarning: "#352400",

        error: "#FFB4AB",
        textOnError: "#690005"
    },

    light: {
        background: "#F6F7FB",
        surface: "#FFFFFF",
        surfaceContainer: "#EEF1F7",
        surfaceContainerHigh: "#E4E9F1",

        surfaceOutline: "#727D8D",
        surfaceOutlineVariant: "#D2D8E2",

        textOnSurface: "#1A202A",
        textOnSurfaceVariant: "#505B6A",

        hoverContainer: "#E7EDF6",
        pressedContainer: "#DCE4EF",
        scrim: "#172235",

        success: "#176B45",
        textOnSuccess: "#FFFFFF",

        warning: "#805600",
        textOnWarning: "#FFFFFF",

        error: "#BA1A1A",
        textOnError: "#FFFFFF"

    }
}

// =========================================
// TECHNICAL COLORS
// =========================================

// Colours that do not vary with the theme (none at the moment).
var technicalColors = {}

// =========================================
// ACCENT THEMES
// =========================================

var accentThemes = {
    "pixel-blue": {
        label: "Pixel Blue",

        dark: {
            primary: "#B4CBEA",
            textOnPrimary: "#1E3249",
            primaryContainer: "#304C6B",
            textOnPrimaryContainer: "#E0ECFA",
            selectedContainer: "#304963",
            textOnSelectedContainer: "#E0ECFA"
        },

        light: {
            primary: "#355F91",
            textOnPrimary: "#FFFFFF",
            primaryContainer: "#D6E5F7",
            textOnPrimaryContainer: "#102C49",
            selectedContainer: "#D8E7F8",
            textOnSelectedContainer: "#102C49"
        }
    },

    "mint-green": {
        label: "Mint Green",

        dark: {
            primary: "#A3D7BF",
            textOnPrimary: "#15372A",
            primaryContainer: "#28533E",
            textOnPrimaryContainer: "#D1F3DF",
            selectedContainer: "#254437",
            textOnSelectedContainer: "#D1F3DF"
        },

        light: {
            primary: "#286B4C",
            textOnPrimary: "#FFFFFF",
            primaryContainer: "#D1F0DD",
            textOnPrimaryContainer: "#0D3A25",
            selectedContainer: "#CDEAD9",
            textOnSelectedContainer: "#0D3A25"
        }
    },

    lavender: {
        label: "Lavender",

        dark: {
            primary: "#D0BCFF",
            textOnPrimary: "#34245D",
            primaryContainer: "#4B3976",
            textOnPrimaryContainer: "#E9DDFF",
            selectedContainer: "#45346B",
            textOnSelectedContainer: "#E9DDFF"
        },

        light: {
            primary: "#6750A4",
            textOnPrimary: "#FFFFFF",
            primaryContainer: "#E9DDFF",
            textOnPrimaryContainer: "#22005D",
            selectedContainer: "#E4D8FA",
            textOnSelectedContainer: "#22005D"
        }
    },

    rose: {
        label: "Rose",

        dark: {
            primary: "#FFB4D0",
            textOnPrimary: "#4B1730",
            primaryContainer: "#66334B",
            textOnPrimaryContainer: "#FFD9E7",
            selectedContainer: "#593047",
            textOnSelectedContainer: "#FFD9E7"
        },

        light: {
            primary: "#A23E69",
            textOnPrimary: "#FFFFFF",
            primaryContainer: "#FFD9E7",
            textOnPrimaryContainer: "#3E0922",
            selectedContainer: "#F8D2E1",
            textOnSelectedContainer: "#3E0922"
        }
    },

    amber: {
        label: "Deep Orange",

        dark: {
            primary: "#FF8A3D",
            textOnPrimary: "#301100",

            primaryContainer: "#6F2B0A",
            textOnPrimaryContainer: "#FFDBC8",

            selectedContainer: "#5A2008",
            textOnSelectedContainer: "#FFDBC8"
        },

        light: {
            primary: "#A64200",
            textOnPrimary: "#FFFFFF",

            primaryContainer: "#FFDBC8",
            textOnPrimaryContainer: "#351000",

            selectedContainer: "#FFDCCB",
            textOnSelectedContainer: "#351000"
        }
    }
}

// =========================================
// PALETTE RESOLUTION
// =========================================

function getPalette(themeId, appearanceMode) {
    var theme = accentThemes[themeId]
        || accentThemes["pixel-blue"]

    var mode = appearanceMode === "light"
        ? "light"
        : "dark"

    var base = basePalettes[mode]
    var accent = theme[mode]

    var result = {}

    // Copy neutral and semantic tokens.
    for (var key in base)
        result[key] = base[key]

    // Copy shared technical tokens.
    for (var technicalKey in technicalColors)
        result[technicalKey] = technicalColors[technicalKey]

    // Merge the selected accent palette.
    for (var accentKey in accent)
        result[accentKey] = accent[accentKey]

    return result
}

// =========================================
// THEME LIST (Settings > Appearance)
// =========================================

function getThemeList() {
    return [
        { id: "pixel-blue", label: "Pixel Blue" },
        { id: "mint-green", label: "Mint Green" },
        { id: "lavender", label: "Lavender" },
        { id: "rose", label: "Rose" },
        { id: "amber", label: "Amber" }
    ]
}
