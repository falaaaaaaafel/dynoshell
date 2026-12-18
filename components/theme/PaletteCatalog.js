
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

        onSurface: "#F5F5F5",
        onSurfaceVariant: "#B6B6B6",

        hoverContainer: "#151515",
        pressedContainer: "#202020",

        scrim: "#000000",

        success: "#8BD5A8",
        onSuccess: "#0A2B1C",

        warning: "#F3C66D",
        onWarning: "#352400",

        error: "#FFB4AB",
        onError: "#690005"
    },

    light: {
        background: "#F6F7FB",
        surface: "#FFFFFF",
        surfaceContainer: "#EEF1F7",
        surfaceContainerHigh: "#E4E9F1",

        surfaceOutline: "#727D8D",
        surfaceOutlineVariant: "#D2D8E2",

        onSurface: "#1A202A",
        onSurfaceVariant: "#505B6A",

        hoverContainer: "#E7EDF6",
        pressedContainer: "#DCE4EF",
        scrim: "#172235",

        success: "#176B45",
        onSuccess: "#FFFFFF",

        warning: "#805600",
        onWarning: "#FFFFFF",

        error: "#BA1A1A",
        onError: "#FFFFFF"

    }
}

// =========================================
// TECHNICAL COLORS
// // =========================================

var technicalColors = {
    mediaMask: "#FFFFFF"
}

// =========================================
// ACCENT THEMES
// =========================================

var accentThemes = {
    "pixel-blue": {
        label: "Pixel Blue",

        dark: {
            primary: "#B4CBEA",
            onPrimary: "#1E3249",
            primaryContainer: "#304C6B",
            onPrimaryContainer: "#E0ECFA",
            selectedContainer: "#304963",
            onSelectedContainer: "#E0ECFA"
        },

        light: {
            primary: "#355F91",
            onPrimary: "#FFFFFF",
            primaryContainer: "#D6E5F7",
            onPrimaryContainer: "#102C49",
            selectedContainer: "#D8E7F8",
            onSelectedContainer: "#102C49"
        }
    },

    "mint-green": {
        label: "Mint Green",

        dark: {
            primary: "#A3D7BF",
            onPrimary: "#15372A",
            primaryContainer: "#28533E",
            onPrimaryContainer: "#D1F3DF",
            selectedContainer: "#254437",
            onSelectedContainer: "#D1F3DF"
        },

        light: {
            primary: "#286B4C",
            onPrimary: "#FFFFFF",
            primaryContainer: "#D1F0DD",
            onPrimaryContainer: "#0D3A25",
            selectedContainer: "#CDEAD9",
            onSelectedContainer: "#0D3A25"
        }
    },

    lavender: {
        label: "Lavender",

        dark: {
            primary: "#D0BCFF",
            onPrimary: "#34245D",
            primaryContainer: "#4B3976",
            onPrimaryContainer: "#E9DDFF",
            selectedContainer: "#45346B",
            onSelectedContainer: "#E9DDFF"
        },

        light: {
            primary: "#6750A4",
            onPrimary: "#FFFFFF",
            primaryContainer: "#E9DDFF",
            onPrimaryContainer: "#22005D",
            selectedContainer: "#E4D8FA",
            onSelectedContainer: "#22005D"
        }
    },

    rose: {
        label: "Rose",

        dark: {
            primary: "#FFB4D0",
            onPrimary: "#4B1730",
            primaryContainer: "#66334B",
            onPrimaryContainer: "#FFD9E7",
            selectedContainer: "#593047",
            onSelectedContainer: "#FFD9E7"
        },

        light: {
            primary: "#A23E69",
            onPrimary: "#FFFFFF",
            primaryContainer: "#FFD9E7",
            onPrimaryContainer: "#3E0922",
            selectedContainer: "#F8D2E1",
            onSelectedContainer: "#3E0922"
        }
    },

    amber: {
        label: "Deep Orange",

        dark: {
            primary: "#FF8A3D",
            onPrimary: "#301100",

            primaryContainer: "#6F2B0A",
            onPrimaryContainer: "#FFDBC8",

            selectedContainer: "#5A2008",
            onSelectedContainer: "#FFDBC8"
        },

        light: {
            primary: "#A64200",
            onPrimary: "#FFFFFF",

            primaryContainer: "#FFDBC8",
            onPrimaryContainer: "#351000",

            selectedContainer: "#FFDCCB",
            onSelectedContainer: "#351000"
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
// THEME LIST FOR FUTURE SETTINGS UI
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

function isValidTheme(themeId) {
    return accentThemes[themeId] !== undefined
}
