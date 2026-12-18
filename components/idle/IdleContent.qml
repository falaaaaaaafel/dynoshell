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
            -root.settings.hoverContentOpticalOffset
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

            OsLogo {
                id: osLogo

                settings: root.settings

                onActivated:
                    root.logoActivated()
            }

            Clock {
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