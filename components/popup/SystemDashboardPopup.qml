import QtQuick
import "../animations/containers"
import "../layout"
import "../data/DashboardModel.js" as DashboardModel
import "../data/SystemMetrics.js" as SystemMetrics
import "../services"
import "dashboard"

Item {
    id: root

    required property var settings
    required property var systemInfo
    required property var powerManager
    required property var systemActionsManager

    property bool active: false

    // Live readings; polls only while the dashboard is open. Replaceable so
    // tests and previews can feed fixed data.
    property var metrics: SystemMetricsManager {
        active: root.active
    }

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

    readonly property var memoryUsage:
        DashboardModel.parseUsage(systemInfo.info.memory)

    readonly property var diskUsage:
        DashboardModel.parseUsage(systemInfo.info.disk)

    readonly property string osName:
        DashboardModel.shortOs(systemInfo.info.os)

    readonly property string identityText:
        (systemInfo.info.hostname || "--")
        + " · Linux "
        + DashboardModel.shortKernel(systemInfo.info.kernel)

    readonly property string cpuText:
        systemInfo.info.cpu
        ? DashboardModel.shortCpu(systemInfo.info.cpu)
        : "--"

    readonly property var detailItems: [
        {
            label: "CPU",
            value: root.cpuText,
            hint: (systemInfo.info.cpu_threads || "--") + " threads"
        },
        {
            label: "GPU",
            value: DashboardModel.shortGpu(systemInfo.info.gpu),
            hint: ""
        },
        {
            label: "Swap",
            value: root.metrics.swapPercent === null
                ? "None"
                : Math.round(root.metrics.swapPercent) + "% used",
            hint: ""
        },
        {
            label: "Load average",
            value: root.metrics.load === null
                ? "--"
                : root.metrics.load.map(v => v.toFixed(2)).join("  "),
            hint: "1 · 5 · 15 min"
        }
    ]

    readonly property string cpuLiveText:
        root.metrics.cpuPercent === null
        ? "--"
        : Math.round(root.metrics.cpuPercent) + "%"

    readonly property string cpuLiveDetail:
        root.metrics.tempC === null
        ? "No temperature sensor"
        : Math.round(root.metrics.tempC) + " °C"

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

                    AdaptiveIcon {
                        settings: root.settings
                        tintColor: root.settings.popupColors.common.text

                        anchors.centerIn: parent

                        width: 18
                        height: 18

                        source:
                            root.settings.inputIconSource("search")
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
                    textFormat: Text.PlainText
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
            // IDENTITY
            // =================================

            Rectangle {
                id: identityCard

                width: parent.width
                height: 64

                radius: root.settings.popupContentRadius(
                    root.sharedSurfaceParentRadius,
                    root.settings.dashboardPopupPadding,
                    0,
                    width,
                    height
                )

                color:
                    root.settings.dashboardAccentContainer

                Image {
                    id: identityLogo

                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter

                    width: 36
                    height: 36

                    source: root.settings.resolvedOsLogoSource

                    sourceSize: Qt.size(72, 72)
                    fillMode: Image.PreserveAspectFit
                }

                Column {
                    anchors.left: identityLogo.right
                    anchors.leftMargin: 12
                    anchors.right: uptimeBadge.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 3

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width

                        text: root.osName

                        color:
                            root.settings.dashboardTextOnAccentContainer

                        font.family: root.settings.fontFamily
                        font.pixelSize: 15
                        font.weight: Font.DemiBold

                        elide: Text.ElideRight
                    }

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width

                        text: root.identityText

                        color:
                            root.settings.dashboardTextOnAccentContainer
                        opacity: 0.72

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10

                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    id: uptimeBadge

                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter

                    width: uptimeLabel.implicitWidth + 20
                    height: 24
                    radius: 12

                    color:
                        root.settings.popupColors.common.surfaceContainer

                    Text {
                        textFormat: Text.PlainText
                        id: uptimeLabel

                        anchors.centerIn: parent

                        text: "up " + root.systemInfo.uptimeText

                        color: root.settings.popupColors.common.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }
            }

            // =================================
            // RESOURCE GAUGES
            // =================================

            Row {
                id: gaugeRow

                width: parent.width

                spacing: root.settings.dashboardPopupCardSpacing

                readonly property real cellWidth:
                    (width - spacing * 2) / 3

                // Gauges absorb whatever height the fixed rows leave.
                readonly property real cellHeight:
                    Math.max(
                        118,
                        root.height
                        - root.settings.dashboardPopupPadding * 2
                        - root.settings.dashboardPopupHeaderHeight
                        - identityCard.height
                        - informationGrid.height
                        - liveRow.height
                        - root.settings.dashboardPopupCardSpacing * 5
                    )

                RingGauge {
                    width: gaugeRow.cellWidth
                    height: gaugeRow.cellHeight

                    radius: identityCard.radius

                    settings: root.settings

                    label: "Memory"
                    detail:
                        DashboardModel.usageText(root.memoryUsage)

                    available: root.memoryUsage.available
                    percent: root.memoryUsage.percent
                }

                RingGauge {
                    width: gaugeRow.cellWidth
                    height: gaugeRow.cellHeight

                    radius: identityCard.radius

                    settings: root.settings

                    label: "Storage"
                    detail:
                        DashboardModel.usageText(root.diskUsage)

                    available: root.diskUsage.available
                    percent: root.diskUsage.percent
                }

                RingGauge {
                    width: gaugeRow.cellWidth
                    height: gaugeRow.cellHeight

                    radius: identityCard.radius

                    settings: root.settings

                    label: "Battery"
                    detail:
                        root.powerManager.batteryAvailable
                        ? root.powerManager.batteryStatus
                        : "Unavailable"

                    available: root.powerManager.batteryAvailable
                    percent: root.powerManager.batteryPercentage

                    lowIsBad: true
                    warnAt: 80
                    criticalAt: 90
                }
            }

            // =================================
            // LIVE METRICS
            // =================================

            Row {
                id: liveRow

                width: parent.width
                height: 88

                spacing: root.settings.dashboardPopupCardSpacing

                MetricCard {
                    width: (liveRow.width - liveRow.spacing) / 2
                    height: liveRow.height

                    radius: identityCard.radius

                    settings: root.settings

                    label: "CPU usage"
                    value: root.cpuLiveText
                    detail: root.cpuLiveDetail

                    history: root.metrics.cpuHistory
                    maxValue: 100
                }

                MetricCard {
                    width: (liveRow.width - liveRow.spacing) / 2
                    height: liveRow.height

                    radius: identityCard.radius

                    settings: root.settings

                    label: "Network"
                    value: "↓ " + SystemMetrics.formatRate(root.metrics.downBytes)
                    detail: "↑ " + SystemMetrics.formatRate(root.metrics.upBytes)

                    history: root.metrics.downHistory
                    history2: root.metrics.upHistory
                    maxValue: 0
                    floor: 10240
                }
            }

            // =================================
            // HARDWARE
            // =================================

            Grid {
                id: informationGrid

                width: parent.width

                columns: 2

                spacing: root.settings.dashboardPopupCardSpacing

                Repeater {
                    model: root.detailItems

                    delegate: Rectangle {
                        required property var modelData

                        width:
                            (informationGrid.width - informationGrid.spacing) / 2

                        height: 46

                        radius: identityCard.radius

                        color:
                            root.settings.popupColors.common.surfaceContainerHigh

                        Column {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12

                            spacing: 3

                            Text {
                                textFormat: Text.PlainText
                                width: parent.width

                                text:
                                    modelData.hint
                                    ? modelData.label + " · " + modelData.hint
                                    : modelData.label

                                color:
                                    root.settings.popupColors.common.secondaryText

                                font.family: root.settings.fontFamily
                                font.pixelSize:
                                    root.settings.dashboardPopupLabelFontSize

                                elide: Text.ElideRight
                            }

                            Text {
                                textFormat: Text.PlainText
                                width: parent.width

                                text: modelData.value

                                color:
                                    root.settings.popupColors.common.text

                                font.family: root.settings.fontFamily
                                font.pixelSize:
                                    root.settings.dashboardPopupValueFontSize
                                font.weight: Font.Medium

                                maximumLineCount: 1
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                visible: root.systemInfo.loading

                text: "Updating system information..."

                color:
                    root.settings.popupColors.common.secondaryText

                font.pixelSize: 9
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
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