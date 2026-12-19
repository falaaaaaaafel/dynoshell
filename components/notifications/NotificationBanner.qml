import QtQuick
import Quickshell
import "../animations"
import "../layout"
import "../theme"

Item {
    id: root

    required property var settings

    property var notification: null

    property bool active: false
    property bool expanded: false

    signal closeRequested()
    signal actionRequested(var notificationId, string actionKey)

    property alias inputRegion: bannerSurface

    anchors.fill: parent

    // The manager clears `notification` the moment the banner closes; the
    // last one is kept so the exit transition still shows its content.
    property var shown: null

    // 0 = hidden, 1 = fully revealed. Same motion channel and gate as the
    // popups, so the banner enters and leaves like every other surface.
    property real reveal: root.active && root.notification !== null ? 1 : 0

    Behavior on reveal {
        enabled: root.settings.motion.global.motionEnabled

        IslandTransitionAnimation {
            settings: root.settings
            channel: "popup-reveal"
        }
    }

    visible:
        root.shown !== null
        && root.reveal > 0.001

    onNotificationChanged: {
        root.expanded = false

        if (root.notification !== null)
            root.shown = root.notification
    }

    readonly property var shownActions:
        root.shown && Array.isArray(root.shown.actions)
        ? root.shown.actions
        : []

    // =================================
    // ICON RESOLUTION
    // =================================

    readonly property url bundledIcon:
        Qt.resolvedUrl("../../assets/icons/control-centre/notifications.svg")

    // True when the bundled glyph is shown (no icon of its own): it is
    // tinted; an application's own coloured icon never is.
    function usesBundledIcon(value) {
        return String(root.resolveIcon(value)) === String(root.bundledIcon)
    }

    function resolveIcon(value) {

        const icon = String(value || "").trim()

        const fallback = root.bundledIcon

        if (!icon)
            return fallback

        if (
            icon.startsWith("/")
            || icon.startsWith("file://")
            || icon.startsWith("qrc:/")
        ) {
            return icon
        }

        const resolved = Quickshell.iconPath(icon, true)

        return resolved.length > 0
            ? resolved
            : fallback
    }

    // =================================
    // NOTIFICATION DETAILS
    // =================================

    readonly property string detailsText: {

        if (!root.shown)
            return ""

        const item = root.shown

        const details = []

        if (item.category)
            details.push("Category: " + item.category)

        if (item.urgency)
            details.push("Urgency: " + item.urgency)

        if (item.desktop_entry)
            details.push("Application: " + item.desktop_entry)

        return details.join("   •   ")
    }

    // The shadow enters and leaves exactly like the banner (same opacity and
    // same transform); otherwise it stays full size and solid behind a banner
    // that is already fading and shrinking, then vanishes in one frame.
    GlobalShadow {
        anchors.fill: bannerSurface

        z: -1

        opacity: root.reveal

        transform: [
            Translate { y: -(1 - root.reveal) * 14 },
            Scale {
                origin.x: bannerSurface.width / 2
                origin.y: 0
                xScale: 0.96 + 0.04 * root.reveal
                yScale: 0.96 + 0.04 * root.reveal
            }
        ]

        shadowSettings:
            root.settings.shadowSettings

        cornerRadius:
            bannerSurface.radius
    }

    // =================================
    // BANNER SURFACE
    // =================================

    Rectangle {
        id: bannerSurface

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter

        anchors.topMargin:
            root.settings.notificationBannerTopMargin

        width:
            root.expanded
            ? root.settings.notificationBannerExpandedWidth
            : root.settings.notificationBannerWidth

        height:
            root.expanded
            ? root.settings.notificationBannerExpandedHeight
            : root.settings.notificationBannerCollapsedHeight

        opacity: root.reveal

        transform: [
            Translate { y: -(1 - root.reveal) * 14 },
            Scale {
                origin.x: bannerSurface.width / 2
                origin.y: 0
                xScale: 0.96 + 0.04 * root.reveal
                yScale: 0.96 + 0.04 * root.reveal
            }
        ]

        radius:
            root.settings.notificationBannerRadius

        // The palette hands out hex strings; a typed `color` property
        // converts them, so .r/.g/.b are real channels (not undefined).
        readonly property color surfaceBase:
            root.settings.popupColors.common.surface

        color:
            Qt.rgba(
                surfaceBase.r,
                surfaceBase.g,
                surfaceBase.b,
                root.settings.notificationBannerSurfaceOpacity
            )

        border.width:
            root.settings.surfaceOutlineEnabled
            ? root.settings.surfaceOutlineWidth
            : 0

        border.color:
            root.settings.popupColors.common.outline

        // =================================
        // CONTENT
        // =================================

        Column {
            anchors.fill: parent
            anchors.margins: 16

            // Above the whole-banner pointer area so action chips get clicks.
            z: 11

            spacing: 9

            // Application and summary.
            Row {
                width: parent.width
                spacing: 12

                Rectangle {
                    id: appIconFrame

                    width: 42
                    height: 42

                    radius: 13

                    color:
                        root.settings.popupColors.common.accentContainer

                    anchors.verticalCenter: parent.verticalCenter

                    AdaptiveIcon {
                        anchors.fill: parent
                        anchors.margins: 6

                        settings: root.settings

                        source:
                            root.resolveIcon(
                                root.shown
                                ? root.shown.app_icon
                                : ""
                            )

                        sourceSize: Qt.size(64, 64)

                        tintEnabled:
                            root.usesBundledIcon(
                                root.shown
                                ? root.shown.app_icon
                                : ""
                            )

                        tintColor:
                            root.settings.popupColors.common.textOnAccentContainer
                    }
                }

                Column {
                    width:
                        parent.width
                        - appIconFrame.width
                        - parent.spacing

                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 4

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width

                        text:
                            root.shown
                            ? String(
                                root.shown.app_name
                                || "Application"
                            )
                            : ""

                        color:
                            root.settings.popupColors.common.secondaryText

                        font.family:
                            root.settings.fontFamily

                        font.pixelSize:
                            root.settings.notificationCentreAppFontSize

                        maximumLineCount: 1
                        elide: Text.ElideRight
                    }

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width

                        text:
                            root.shown
                            ? String(
                                root.shown.summary || ""
                            )
                            : ""

                        color:
                            root.settings.popupColors.common.text

                        font.family:
                            root.settings.fontFamily

                        font.pixelSize:
                            root.settings.notificationCentreSummaryFontSize

                        font.weight: Font.Medium

                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                        elide: Text.ElideRight
                    }
                }
            }

            // Full notification body.
            Text {
                textFormat: Text.PlainText
                width: parent.width

                visible:
                    root.expanded
                    && root.shown
                    && String(root.shown.body || "").length > 0

                text:
                    root.shown
                    ? String(root.shown.body || "")
                    : ""

                color:
                    root.settings.popupColors.common.text

                font.family:
                    root.settings.fontFamily

                font.pixelSize:
                    root.settings.notificationCentreBodyFontSize

                wrapMode: Text.WordWrap

                maximumLineCount: 5

                elide: Text.ElideRight
            }

            // Additional metadata.
            Text {
                textFormat: Text.PlainText
                width: parent.width

                visible:
                    root.expanded
                    && root.detailsText.length > 0

                text: root.detailsText

                color:
                    root.settings.popupColors.common.secondaryText

                font.family:
                    root.settings.fontFamily

                font.pixelSize:
                    root.settings.notificationCentreAppFontSize

                wrapMode: Text.WordWrap
                maximumLineCount: 2
            }

            // Notification actions (expanded banner only).
            Row {
                visible:
                    root.expanded
                    && root.shownActions.length > 0

                spacing: 8

                Repeater {
                    model: root.shownActions

                    delegate: Rectangle {
                        id: actionChip

                        required property var modelData

                        height: 30
                        width: chipLabel.implicitWidth + 24

                        radius: height / 2

                        color:
                            chipArea.containsMouse
                            ? root.settings.popupColors.common.hover
                            : root.settings.popupColors.common.accentContainer

                        Text {
                            textFormat: Text.PlainText
                            id: chipLabel

                            anchors.centerIn: parent

                            text: actionChip.modelData.label

                            color:
                                root.settings.popupColors.common.textOnAccentContainer

                            font.family: root.settings.fontFamily
                            font.pixelSize:
                                root.settings.notificationCentreAppFontSize
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: chipArea

                            anchors.fill: parent

                            z: 20

                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                root.actionRequested(
                                    root.shown.id,
                                    actionChip.modelData.key
                                )
                                root.closeRequested()
                            }
                        }
                    }
                }
            }

            Text {
                textFormat: Text.PlainText
                visible: root.expanded

                text: "Left click: close  ·  Right click: collapse"

                color:
                    root.settings.popupColors.common.secondaryText

                font.family:
                    root.settings.fontFamily

                font.pixelSize: 9
            }
        }

        // =================================
        // POINTER INTERACTION
        // =================================

        MouseArea {
            anchors.fill: parent

            z: 10

            acceptedButtons:
                Qt.LeftButton
                | Qt.RightButton

            preventStealing: true

            cursorShape: Qt.PointingHandCursor

            onClicked: mouse => {

                if (mouse.button === Qt.LeftButton) {
                    root.closeRequested()
                    return
                }

                if (mouse.button === Qt.RightButton) {
                    root.expanded = !root.expanded
                    return
                }
            }
        }

        // =================================
        // EXPANSION MOTION
        // =================================

        Behavior on height {
            enabled:
                root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                settings: root.settings
                channel: "popup-reveal"
            }
        }

        Behavior on width {
            enabled:
                root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                settings: root.settings
                channel: "popup-reveal"
            }
        }
    }
}