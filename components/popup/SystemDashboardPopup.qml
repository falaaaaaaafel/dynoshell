import QtQuick
import "../animations/containers"

Item {
    id: root

    required property var settings
    required property var systemInfo
    required property var powerManager
    required property var systemActionsManager

    property bool active: false

    property real sharedSurfaceParentRadius:
        settings.dashboardPopupRadius

    property real sharedSurfaceSideInset:
        settings.dashboardPopupOuterInset

    signal spotlightRequested()
    signal settingsRequested()

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(
            sharedSurfaceParentRadius,
            sharedSurfaceSideInset,
            width,
            height
        )

    implicitWidth:
        settings.dashboardPopupWidth

    implicitHeight:
        settings.dashboardPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // INFORMATION MODEL
    // =================================

    readonly property var detailItems: [

        {
            label: "Operating System",
            value: systemInfo.info.os || "Loading..."
        },

        {
            label: "Kernel",
            value: systemInfo.info.kernel || "--"
        },

        {
            label: "CPU",
            value: systemInfo.info.cpu
                ? systemInfo.info.cpu
                    + " · "
                    + systemInfo.info.cpu_threads
                    + " threads"
                : "--"
        },

        {
            label: "GPU",
            value: systemInfo.info.gpu || "--"
        },

        {
            label: "Memory",
            value: systemInfo.memoryText
        },

        {
            label: "Storage",
            value: systemInfo.diskText
        },

        {
            label: "Hostname",
            value: systemInfo.info.hostname || "--"
        },

        {
            label: "Uptime",
            value: systemInfo.uptimeText
        }
    ]

    // =================================
    // LAZY SNAPSHOT
    // =================================

    onActiveChanged: {

        if (root.active)
            root.systemInfo.refresh()
    }

    // =================================
    // DASHBOARD CONTENT
    // =================================

    MotionReveal {
        anchors.fill: parent

        settings: root.settings

        active: root.active

        profile: "popup"

        // Background must participate in the same reveal lifecycle.
        Rectangle {
            anchors.fill: parent

            radius: root.sharedSurfaceRadius

            color:
                root.settings.popupColors.common.surfaceContainer

            border.width:
                root.settings.surfaceOutlineEnabled
                ? root.settings.surfaceOutlineWidth
                : 0

            border.color:
                root.settings.popupColors.common.outline
        }


        Column {
            anchors.fill: parent

            anchors.margins:
                root.settings.dashboardPopupPadding

            spacing:
                root.settings.dashboardPopupCardSpacing

            // =================================
            // HEADER
            // =================================

            Row {
                width: parent.width

                height:
                    root.settings.dashboardPopupHeaderHeight

                spacing: 10

                // Spotlight search button.
                Rectangle {

                    width: 32
                    height: 32
                    radius: 16

                    color:
                        searchHover.hovered
                        ? root.settings.popupColors.common.hover
                        : "transparent"

                    Image {
                        anchors.centerIn: parent

                        width: 18
                        height: 18

                        source:
                            root.settings.inputIconSource("search")

                        fillMode:
                            Image.PreserveAspectFit
                    }

                    HoverHandler {
                        id: searchHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped:
                            root.spotlightRequested()
                    }
                }

                Text {
                    width: parent.width - 84

                    height: parent.height

                    text: "System Information"

                    color:
                        root.settings.popupColors.common.text

                    font.family:
                        root.settings.fontFamily

                    font.pixelSize:
                        root.settings.dashboardPopupTitleFontSize

                    font.weight: Font.Medium

                    verticalAlignment:
                        Text.AlignVCenter
                }

                // Settings button.
                Rectangle {

                    width: 32
                    height: 32
                    radius: 16

                    color:
                        settingsHover.hovered
                        ? root.settings.popupColors.common.hover
                        : "transparent"

                    Image {
                        anchors.centerIn: parent

                        width: 17
                        height: 17

                        source:
                            root.settings.generalIconSource("settings")

                        sourceSize: Qt.size(32, 32)
                        fillMode: Image.PreserveAspectFit
                    }

                    HoverHandler {
                        id: settingsHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped:
                            root.settingsRequested()
                    }
                }
            }

            // =================================
            // SYSTEM DETAILS
            // =================================

            Grid {
                id: informationGrid

                width: parent.width

                columns: 2

                spacing:
                    root.settings.dashboardPopupCardSpacing

                Repeater {
                    model: root.detailItems

                    delegate: Rectangle {

                        required property var modelData

                        width:
                            (
                                informationGrid.width
                                - informationGrid.spacing
                            ) / 2

                        height:
                            root.settings.dashboardPopupCardHeight

                        radius: root.settings.popupContentRadius(
                            root.sharedSurfaceParentRadius,
                            root.settings.dashboardPopupPadding,
                            0,
                            width,
                            height
                        )

                        color:
                            root.settings.popupColors.common.surfaceContainerHigh

                        Column {
                            anchors.fill: parent

                            anchors.margins: 10

                            spacing: 5

                            Text {
                                width: parent.width

                                text:
                                    modelData.label

                                color:
                                    root.settings.popupColors.common.secondaryText

                                font.family:
                                    root.settings.fontFamily

                                font.pixelSize:
                                    root.settings.dashboardPopupLabelFontSize

                                maximumLineCount: 1

                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width

                                text:
                                    modelData.value

                                color:
                                    root.settings.popupColors.common.text

                                font.family:
                                    root.settings.fontFamily

                                font.pixelSize:
                                    root.settings.dashboardPopupValueFontSize

                                font.weight: Font.Medium

                                wrapMode: Text.WordWrap

                                maximumLineCount: 2

                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            // =================================
            // BATTERY INFORMATION
            // =================================

            Rectangle {
                width: parent.width

                height: 34

                radius: 12

                color:
                    root.settings.popupColors.common.surfaceContainerHigh

                Row {
                    anchors.fill: parent

                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    spacing: 6

                    Text {
                        text: "Battery"

                        color:
                            root.settings.popupColors.common.secondaryText

                        font.pixelSize: 10

                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        width: parent.width - 48

                        text:
                            root.powerManager.batteryAvailable
                            ? root.powerManager.batteryStatus
                                + " · "
                                + root.powerManager.batteryPercentage
                                + "% · "
                                + root.powerManager.batteryHealthText
                                + " health"
                            : "Unavailable"

                        color:
                            root.settings.popupColors.common.text

                        font.pixelSize: 10

                        elide: Text.ElideRight

                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Text {
                visible: root.systemInfo.loading

                text: "Updating system information..."

                color:
                    root.settings.popupColors.common.secondaryText

                font.pixelSize: 9
            }

            Text {
                visible:
                    root.systemInfo.errorMessage.length > 0

                text:
                    root.systemInfo.errorMessage

                color:
                    root.settings.popupColors.common.error

                font.pixelSize: 9

                wrapMode: Text.WordWrap
            }
        }
    }
}