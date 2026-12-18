import QtQuick
import Quickshell
import "../animations"
import "../theme"

Item {
    id: root

    required property var settings

    property var notification: null

    property bool active: false
    property bool expanded: false

    signal closeRequested()

    property alias inputRegion: bannerSurface

    anchors.fill: parent

    visible:
        root.active
        && root.notification !== null

    onNotificationChanged:
        root.expanded = false

    // =================================
    // ICON RESOLUTION
    // =================================

    function resolveIcon(value) {

        const icon = String(value || "").trim()

        const fallback = Qt.resolvedUrl(
            "../../assets/icons/control-centre/notifications.svg"
        )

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

        if (!root.notification)
            return ""

        const item = root.notification

        const details = []

        if (item.category)
            details.push("Category: " + item.category)

        if (item.urgency)
            details.push("Urgency: " + item.urgency)

        if (item.desktop_entry)
            details.push("Application: " + item.desktop_entry)

        const actionTitles = Object.values(
            item.actions || {}
        )

        if (actionTitles.length > 0) {
            details.push(
                "Actions: " + actionTitles.join(" · ")
            )
        }

        return details.join("   •   ")
    }

    GlobalShadow {
        anchors.fill: bannerSurface

        z: -1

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

        radius:
            root.settings.notificationBannerRadius

        color: {
            const base =
                root.settings.popupColors.common.surface

            return Qt.rgba(
                base.r,
                base.g,
                base.b,
                root.settings.notificationBannerSurfaceOpacity
            )
        }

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

                    Image {
                        anchors.fill: parent
                        anchors.margins: 6

                        source:
                            root.resolveIcon(
                                root.notification
                                ? root.notification.app_icon
                                : ""
                            )

                        sourceSize: Qt.size(64, 64)

                        fillMode: Image.PreserveAspectFit

                        asynchronous: true
                        smooth: true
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
                        width: parent.width

                        text:
                            root.notification
                            ? String(
                                root.notification.app_name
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
                        width: parent.width

                        text:
                            root.notification
                            ? String(
                                root.notification.summary || ""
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
                width: parent.width

                visible:
                    root.expanded
                    && root.notification
                    && String(root.notification.body || "").length > 0

                text:
                    root.notification
                    ? String(root.notification.body || "")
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

            Text {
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