
import QtQuick
import Quickshell
import "../layout"
import "../theme"
import "../data/NotificationModel.js" as NotificationModel

Item {
    id: root

    // =================================
    // REQUIRED PROPERTIES
    // =================================

    required property var settings
    required property var manager

    property bool active: false

    // =================================
    // UNIFIED TRANSITION CONTROLLER
    // =================================

    property real transitionProgress: 0

    property bool closeCompletionPending: false

    function completeCloseTransition() {

        if (
            root.active
            || !root.closeCompletionPending
            || root.transitionProgress > 0.001
        )
            return

        root.closeCompletionPending = false

        // Defer window lifecycle changes until
        // the current animation callback has finished.
        Qt.callLater(() => {

            if (
                root.active
                || root.transitionProgress > 0.001
            )
                return

            root.closeAnimationFinished()
        })
    }

    onActiveChanged: {

        if (root.active) {

            root.closeCompletionPending = false
            root.transitionProgress = 1

        } else {

            root.closeCompletionPending = true
            root.transitionProgress = 0

            // Handles disabled motion or an already-closed state.
            Qt.callLater(root.completeCloseTransition)
        }
    }

    Behavior on transitionProgress {
        enabled:
            root.settings.motion.global.motionEnabled

        NumberAnimation {
            duration:
                root.settings.motion.popup.transitionDuration

            easing.type:
                root.settings.motion.popup.easing

            // Only complete after natural animation finish.
            onFinished:
                Qt.callLater(root.completeCloseTransition)
        }
    }

    signal closeRequested()
    signal closeAnimationFinished()

    // =================================
    // FULLSCREEN GEOMETRY
    // =================================

    readonly property int visibleRowCount:
        Math.min(
            manager.notificationCount,
            settings.notificationCentrePopupMaxRows
        )

    // Rows, the gaps between them and one header per application. Without the
    // headers the list was always taller than its viewport, so the last row
    // was cut off even for a handful of notifications.
    readonly property real naturalListHeight:
        visibleRowCount
        * settings.notificationCentrePopupRowHeight
        + Math.max(0, visibleRowCount - 1)
        * settings.notificationCentrePopupRowSpacing
        + NotificationModel.sectionCount(manager.notifications, visibleRowCount)
        * settings.notificationCentrePopupGroupHeaderHeight

    readonly property real maximumPanelHeight:
        Math.max(
            320,
            Math.min(
                settings.notificationCentrePopupMaxHeight,
                height * 0.84
            )
        )

    readonly property real maximumListHeight:
        Math.max(
            120,
            maximumPanelHeight
            - settings.notificationCentrePopupPadding * 2
            - settings.notificationCentrePopupHeaderHeight
            - settings.notificationCentrePopupSectionSpacing
        )

    readonly property real listViewportHeight:
        Math.min(
            naturalListHeight,
            maximumListHeight
        )

    readonly property real popupPanelWidth:
        Math.max(
            320,
            Math.min(
                settings.notificationCentrePopupWidth,
                width - 48
            )
        )

    readonly property real popupPanelHeight:
        settings.notificationCentrePopupPadding * 2
        + settings.notificationCentrePopupHeaderHeight
        + settings.notificationCentrePopupSectionSpacing
        + listViewportHeight

    anchors.fill: parent

    // For layout tests.
    readonly property alias listView: notificationList
    readonly property alias listEdgeMaskItem: listEdgeMask
    readonly property alias panelSurface: popupSurface

    // =================================
    // ICON RESOLUTION
    // =================================

    readonly property url bundledNotificationIcon:
        Qt.resolvedUrl("../../assets/icons/control-centre/notifications.svg")

    // True when the notification has no usable icon of its own and the
    // bundled glyph is shown. That glyph is tinted; an application's own
    // coloured icon never is.
    function usesBundledIcon(iconValue) {
        return String(root.resolveNotificationIcon(iconValue))
            === String(root.bundledNotificationIcon)
    }

    function resolveNotificationIcon(iconValue) {
        const icon = String(iconValue || "").trim()

        const fallback = root.bundledNotificationIcon

        if (!icon)
            return fallback

        if (
            icon.startsWith("/")
            || icon.startsWith("file://")
            || icon.startsWith("qrc:/")
        ) {
            return icon
        }

        const themeIcon = Quickshell.iconPath(icon, true)

        return themeIcon.length > 0
            ? themeIcon
            : fallback
    }

    // =================================
    // CLICK-OUTSIDE AREA
    // =================================

    // Invisible: a click outside the panel closes it. There is no dimming
    // backdrop; the panel floats over the desktop.
    MouseArea {
        id: popupBackdrop

        anchors.fill: parent

        enabled: root.active

        acceptedButtons: Qt.LeftButton

        onClicked:
            root.closeRequested()
    }

    // =================================
    // ANIMATED CONTENT
    // =================================
    
   Item {
        id: popupContentLayer

        anchors.fill: parent

        GlobalShadow {
            anchors.fill: popupSurface

            z: -1

            opacity:
                popupSurface.opacity

            scale:
                popupSurface.scale

            transformOrigin:
                popupSurface.transformOrigin

            shadowSettings:
                root.settings.shadowSettings

            cornerRadius:
                popupSurface.radius
        }

        Rectangle {
            id: popupSurface

            opacity: root.transitionProgress

            scale:
                0.965
                + 0.035 * root.transitionProgress

            transformOrigin: Item.Top

            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter

            anchors.topMargin:
            root.settings.notificationBannerTopMargin
            + (1 - root.transitionProgress) * 3

            width:
                root.popupPanelWidth

            height:
                root.popupPanelHeight

            radius:
                root.settings.notificationCentrePopupRadius

            // The palette hands out hex strings; a typed `color` property
            // converts them, so .r/.g/.b are real channels (not undefined).
            readonly property color surfaceBase:
                root.settings.popupColors.common.surface

            color:
                Qt.rgba(
                    surfaceBase.r,
                    surfaceBase.g,
                    surfaceBase.b,
                    root.settings.notificationCentrePopupSurfaceOpacity
                )

            border.width:
                root.settings.surfaceOutlineEnabled
                ? root.settings.surfaceOutlineWidth
                : 0

            border.color:
                root.settings.popupColors.common.outline

            // =================================
            // CONTENT LAYOUT
            // =================================

            Column {
                id: popupContent

                x: root.settings.notificationCentrePopupPadding
                y: root.settings.notificationCentrePopupPadding

                width:
                    parent.width
                    - root.settings.notificationCentrePopupPadding * 2

                height:
                    parent.height
                    - root.settings.notificationCentrePopupPadding * 2

                spacing:
                    root.settings.notificationCentrePopupSectionSpacing

                // =================================
                // HEADER
                // =================================

                Item {
                    id: header

                    width: parent.width

                    height:
                        root.settings.notificationCentrePopupHeaderHeight

                    AdaptiveIcon {
                        id: headerIcon

                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        width: 17
                        height: 17

                        settings: root.settings

                        source:
                            Qt.resolvedUrl(
                                "../../assets/icons/control-centre/notifications.svg"
                            )

                        tintColor:
                            root.settings.popupColors.common.accent
                    }

                    Text {
                        textFormat: Text.PlainText
                        id: headerTitle

                        anchors.left: headerIcon.right
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter

                        text: "Notifications"

                        color:
                            root.settings.popupColors.common.text

                        font.family:
                            root.settings.fontFamily

                        font.pixelSize:
                            root.settings.notificationCentreHeaderFontSize

                        font.weight: Font.Medium
                    }

                    Rectangle {
                        id: countBadge

                        anchors.left: headerTitle.right
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter

                        width: 25
                        height: 21

                        radius: 10

                        color:
                            root.settings.popupColors.common.accentContainer

                        Text {
                            textFormat: Text.PlainText
                            anchors.centerIn: parent

                            text:
                                String(root.manager.notificationCount)

                            color:
                                root.settings.popupColors.common.textOnAccentContainer

                            font.family:
                                root.settings.fontFamily

                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }
                    }

                    // =================================
                    // CLOSE BUTTON
                    // =================================

                    Rectangle {
                        id: closeButton

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        width: 62
                        height: 30

                        radius: 15

                        color:
                            closeHover.hovered
                            ? root.settings.popupColors.common.hover
                            : "transparent"

                        Text {
                            textFormat: Text.PlainText
                            anchors.fill: parent

                            text: "Close"

                            color:
                                root.settings.popupColors.common.text

                            font.family:
                                root.settings.fontFamily

                            font.pixelSize: 11
                            font.weight: Font.Medium

                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        HoverHandler {
                            id: closeHover

                            blocking: false
                        }

                        MouseArea {
                            anchors.fill: parent

                            acceptedButtons: Qt.LeftButton

                            cursorShape: Qt.PointingHandCursor

                            onClicked:
                                root.closeRequested()
                        }
                    }
                }

                // =================================
                // NOTIFICATION LIST
                // =================================

                ListView {
                    id: notificationList

                    width: parent.width

                    height: root.listViewportHeight

                    clip: true

                    // The list dissolves into the panel at both edges (alpha
                    // mask: no strip of surface colour has to match the panel).
                    layer.enabled: listEdgeMask.active
                    layer.effect: listEdgeMask.effect

                    spacing:
                        root.settings.notificationCentrePopupRowSpacing

                    boundsBehavior:
                        Flickable.StopAtBounds

                    model:
                        root.manager.notifications

                    // One header per application: name, count and mute.
                    section.property: "app"
                    section.criteria: ViewSection.FullString

                    section.delegate: Item {
                        id: groupHeader

                        required property string section

                        readonly property bool muted:
                            root.manager.isAppMuted(groupHeader.section)

                        readonly property int count:
                            root.manager.notifications.filter(
                                item => item.app === groupHeader.section
                            ).length

                        width: notificationList.width
                        height: root.settings.notificationCentrePopupGroupHeaderHeight

                        Text {
                            textFormat: Text.PlainText
                            anchors.left: parent.left
                            anchors.leftMargin: 4
                            anchors.right: muteChip.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter

                            text:
                                groupHeader.section
                                + "  ·  " + groupHeader.count
                                + (groupHeader.muted ? "  ·  Muted" : "")

                            color:
                                root.settings.popupColors.common.secondaryText

                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium

                            elide: Text.ElideRight
                        }

                        Rectangle {
                            id: muteChip

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter

                            width: muteLabel.implicitWidth + 20
                            height: 22
                            radius: 11

                            color:
                                muteHover.hovered
                                ? root.settings.popupColors.common.hover
                                : "transparent"

                            border.width: 1
                            border.color:
                                root.settings.popupColors.common.outlineVariant

                            Text {
                                textFormat: Text.PlainText
                                id: muteLabel

                                anchors.centerIn: parent

                                text: groupHeader.muted ? "Unmute" : "Mute"

                                color: root.settings.popupColors.common.text

                                font.family: root.settings.fontFamily
                                font.pixelSize: 10
                            }

                            HoverHandler {
                                id: muteHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped:
                                    root.manager.toggleMuteApp(groupHeader.section)
                            }
                        }
                    }

                    delegate: Item {
                        id: notificationDelegate

                        required property var modelData

                        width: notificationList.width

                        height:
                            root.settings.notificationCentrePopupRowHeight

                        // ---------------------------------
                        // ROW SURFACE
                        // ---------------------------------

                        Rectangle {
                            anchors.fill: parent

                            radius: 14

                            readonly property color rowBase:
                                root.settings.popupColors.common.surfaceContainer

                            color:
                                Qt.rgba(
                                    rowBase.r,
                                    rowBase.g,
                                    rowBase.b,
                                    root.settings.notificationCentrePopupRowOpacity
                                )
                        }

                        // ---------------------------------
                        // ROW CONTENT
                        // ---------------------------------

                        Row {
                            anchors.fill: parent
                            anchors.margins: 10

                            spacing: 10

                            // Application icon.
                            Rectangle {
                                id: appIconFrame

                                width: 34
                                height: 34

                                radius: 11

                                color:
                                    root.settings.popupColors.common.accentContainer

                                anchors.verticalCenter: parent.verticalCenter

                                AdaptiveIcon {
                                    id: applicationIcon

                                    anchors.fill: parent
                                    anchors.margins: 5

                                    settings: root.settings

                                    source:
                                        root.resolveNotificationIcon(
                                            notificationDelegate.modelData.app_icon
                                        )

                                    sourceSize: Qt.size(48, 48)

                                    tintEnabled:
                                        root.usesBundledIcon(
                                            notificationDelegate.modelData.app_icon
                                        )

                                    tintColor:
                                        root.settings.popupColors.common.textOnAccentContainer
                                }
                            }

                            // Notification text.
                            Column {
                                width:
                                    parent.width
                                    - appIconFrame.width
                                    - dismissButton.width
                                    - (actionColumn.visible
                                        ? actionColumn.width + parent.spacing
                                        : 0)
                                    - parent.spacing * 2

                                anchors.verticalCenter: parent.verticalCenter

                                spacing: 2

                                Text {
                                    textFormat: Text.PlainText
                                    width: parent.width

                                    text:
                                        String(
                                            notificationDelegate.modelData.app_name
                                            || "Application"
                                        )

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
                                        String(
                                            notificationDelegate.modelData.summary
                                            || ""
                                        )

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

                                    textFormat: Text.PlainText
                                }

                                Text {
                                    width: parent.width

                                    visible:
                                        String(
                                            notificationDelegate.modelData.body
                                            || ""
                                        ).length > 0

                                    text:
                                        String(
                                            notificationDelegate.modelData.body
                                            || ""
                                        )

                                    color:
                                        root.settings.popupColors.common.secondaryText

                                    font.family:
                                        root.settings.fontFamily

                                    font.pixelSize:
                                        root.settings.notificationCentreBodyFontSize

                                    maximumLineCount: 1

                                    elide: Text.ElideRight

                                    wrapMode: Text.WordWrap

                                    textFormat: Text.PlainText
                                }
                            }

                        // =================================
                        // ACTION BUTTONS (up to two)
                        // =================================

                        Column {
                            id: actionColumn

                            anchors.verticalCenter: parent.verticalCenter

                            visible:
                                notificationDelegate.modelData.actions.length > 0

                            width: 78
                            spacing: 6

                            Repeater {
                                model:
                                    notificationDelegate.modelData.actions.slice(0, 2)

                                delegate: Rectangle {
                                    id: actionChip

                                    required property var modelData

                                    width: actionColumn.width
                                    height: 24
                                    radius: 12

                                    color:
                                        actionHover.hovered
                                        ? root.settings.popupColors.common.accentContainer
                                        : root.settings.popupColors.common.surfaceContainerHigh

                                    Text {
                                        textFormat: Text.PlainText
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8

                                        text: actionChip.modelData.label

                                        color: root.settings.popupColors.common.text

                                        font.family: root.settings.fontFamily
                                        font.pixelSize: 10
                                        font.weight: Font.Medium

                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter

                                        elide: Text.ElideRight
                                    }

                                    HoverHandler {
                                        id: actionHover

                                        cursorShape: Qt.PointingHandCursor
                                    }

                                    TapHandler {
                                        onTapped:
                                            root.manager.invokeAction(
                                                notificationDelegate.modelData.id,
                                                actionChip.modelData.key
                                            )
                                    }
                                }
                            }
                        }

                        // =================================
                        // DISMISS NOTIFICATION
                        // =================================

                        Rectangle {
                            id: dismissButton

                            width: 26
                            height: 26

                            radius: 13

                            anchors.verticalCenter: parent.verticalCenter

                            color:
                                dismissHover.hovered
                                ? root.settings.popupColors.common.hover
                                : "transparent"

                            AdaptiveIcon {
                                settings: root.settings
                                tintColor: root.settings.popupColors.common.text

                                anchors.centerIn: parent

                                width: 13
                                height: 13

                                source:
                                    root.settings.inputIconSource("close")
                            }

                            HoverHandler {
                                id: dismissHover

                                blocking: false
                            }

                            MouseArea {
                                anchors.fill: parent

                                z: 1

                                acceptedButtons: Qt.LeftButton

                                cursorShape: Qt.PointingHandCursor

                                onClicked:
                                    root.manager.dismissNotification(
                                        notificationDelegate.modelData.id
                                    )
                            }
                        }
                        
                        }
                    }
                }
            }

            // Alpha mask that makes the list dissolve at its edges.
            ScrollEdgeMask {
                id: listEdgeMask

                view: notificationList

                fadeSize: root.settings.inputPopupEdgeFadeSize
                strength: root.settings.inputPopupEdgeFadeStrength
            }
        }
    }
}
