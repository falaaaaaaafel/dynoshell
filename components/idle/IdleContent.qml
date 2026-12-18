import QtQuick

Item {
    id: root

    required property var settings
    required property var timeSource
    required property real surfaceProgress

    signal logoActivated()

    readonly property bool logoHovered:
        osLogo.pointerHovered

    readonly property real compactContentWidth:
        contentRow.implicitWidth

    readonly property real expandedContentWidth:
        Math.max(
            contentRow.implicitWidth,
            dateContent.naturalWidth
        )

    // =================================
    // UNIFIED MORPH PROGRESS
    // =================================

    readonly property real progress:
        Math.max(
            0.0,
            Math.min(1.0, root.surfaceProgress)
        )

    // Content magnification follows the
    // actual rendered Island progress.
    readonly property real contentScale:
        1.0
        + (
            root.settings.effectiveHoverContentScale
            - 1.0
        ) * root.progress

    // Reconstruct the current surface height.
    readonly property real visualSurfaceHeight:
        root.settings.pillHeight
        + (
            root.settings.expandedHeight
            - root.settings.pillHeight
        ) * root.progress

    // Scale is applied around the content centre.
    // Divide to obtain its unscaled layout height.
    readonly property real layoutHeight:
        visualSurfaceHeight
        / Math.max(contentScale, 0.001)

    // Date reveal follows the same progress.
    readonly property real currentDateSpacing:
        root.settings.dateSpacing * root.progress

    readonly property real currentHeaderHeight:
        root.settings.pillHeight
        + (
            root.settings.hoverContentHeaderHeight
            - root.settings.pillHeight
        ) * root.progress

    readonly property real currentContentVerticalInset:
        root.settings.hoverContentVerticalInset
        * root.progress

    readonly property real currentDateHeight:
        Math.max(
            0,
            layoutHeight
            - currentHeaderHeight
            - currentDateSpacing
            - currentContentVerticalInset * 2
        )

    // =================================
    // OPTICAL VERTICAL BALANCE
    // =================================
    //
    // Boxes are centred, glyphs are not: the date's line box has empty space
    // under its baseline and the header's box is taller than the logo. The
    // visible gap above the header and below the date are measured at full
    // expansion and the content is shifted by half of their difference so
    // both read equal (see LayoutMath.opticalBalanceOffset).

    FontMetrics {
        id: dateMetrics

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.dateFontSize
        font.weight: root.settings.normalFontWeight
    }

    FontMetrics {
        id: clockMetrics

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.clockFontSize
        font.weight: root.settings.mediumFontWeight
    }

    readonly property real headerBoxHeight:
        root.settings.hoverContentHeaderHeight

    // Top-most visible pixel of the header: the logo or the clock digits.
    readonly property real visibleTopGap:
        Math.min(
            (headerBoxHeight - root.settings.logoSize) / 2,
            root.settings.capTopGap(
                headerBoxHeight,
                clockMetrics.height,
                clockMetrics.ascent,
                clockMetrics.capitalHeight
            )
        )

    readonly property real visibleBottomGap:
        root.settings.baselineBottomGap(
            Math.max(root.settings.dateFontSize + 2, 12),
            dateMetrics.height,
            dateMetrics.ascent
        )

    readonly property real opticalOffset:
        root.settings.hoverContentOpticalOffset
        + root.settings.opticalBalanceOffset(
            visibleTopGap,
            visibleBottomGap
        )

    // =================================
    // CONTENT GEOMETRY
    // =================================

    implicitWidth: expandedContentWidth
    implicitHeight: layoutHeight

    width: implicitWidth
    height: implicitHeight

    scale: contentScale

    transformOrigin: Item.Center

    // =================================
    // CONTENT LAYOUT
    // =================================

    Column {
        id: contentColumn

        anchors.centerIn: parent

        // Optical vertical alignment.
        anchors.verticalCenterOffset:
            -root.opticalOffset
            * root.progress

        width: root.width

        spacing:
            root.currentDateSpacing

        // ---------------------------------
        // LOGO + CLOCK
        // ---------------------------------

        Row {
            id: contentRow

            anchors.horizontalCenter: parent.horizontalCenter

            height: root.currentHeaderHeight
            spacing: root.settings.itemSpacing

            // Both children take the header's own height. Their implicit
            // height is the pill height (30), taller than the expanded
            // header (24); top-aligned in the Row, their glyphs sat 3 px low.
            OsLogo {
                id: osLogo

                height: contentRow.height

                settings: root.settings

                onActivated:
                    root.logoActivated()
            }

            Clock {
                height: contentRow.height

                settings: root.settings
                timeSource: root.timeSource
            }
        }

        // ---------------------------------
        // DATE
        // ---------------------------------

        IdleDate {
            id: dateContent

            settings: root.settings
            timeSource: root.timeSource

            revealProgress: root.progress

            width: root.width
            height: root.currentDateHeight
        }
    }
}