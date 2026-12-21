
import Quickshell
import QtQuick
import QtQuick.Controls
import "../animations/containers"
import "../layout"
import "../data/TimeDate.js" as TimeDate

Item {
    id: root

    required property var settings

    // Live parent geometry from the shared Island surface.
    property real sharedSurfaceParentRadius:
        settings.calendarPopupRadius

    property real sharedSurfaceSideInset:
        settings.calendarPopupOuterInset

    property bool active: false

    // TimeDateManager (the world clocks' offsets), or null.
    property var timeDate: null

    // ReminderManager (the reminders of this calendar), or null.
    property var reminders: null

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(
            sharedSurfaceParentRadius,
            sharedSurfaceSideInset,
            width,
            height
        )

    implicitWidth: settings.calendarPopupWidth
    implicitHeight: settings.calendarPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // CALENDAR STATE
    // =================================

    readonly property var calendarLocale:
        Qt.locale(settings.calendarLocaleName)

    // The grid starts on the day chosen in Settings > Date & Time.
    readonly property var gridLocale:
        Qt.locale(settings.calendarGridLocaleName)

    readonly property real weekColumnWidth: settings.calendarWeekNumbers ? 26 : 0

    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
    }

    property date selectedDate: systemClock.date

    property int displayedMonth:
        systemClock.date.getMonth()

    property int displayedYear:
        systemClock.date.getFullYear()

    // =================================
    // CALENDAR FUNCTIONS
    // =================================

    function selectDate(date) {
        selectedDate = date
        displayedMonth = date.getMonth()
        displayedYear = date.getFullYear()
    }

    function changeMonth(offset) {
        const nextDate = new Date(
            displayedYear,
            displayedMonth + offset,
            1
        )

        displayedMonth = nextDate.getMonth()
        displayedYear = nextDate.getFullYear()
    }

    function goToday() {
        selectDate(systemClock.date)
    }

    // Each opening starts on today: a month browsed earlier (or the day the
    // popup was first opened, once the bindings above were broken) stayed
    // shown before (R53).
    onActiveChanged: if (root.active) root.goToday()

    function isSameDate(first, second) {
        return first.getFullYear() === second.getFullYear()
            && first.getMonth() === second.getMonth()
            && first.getDate() === second.getDate()
    }

    // =================================
    // MAIN SURFACE
    // =================================

    // Calendar popup surface.
        Rectangle {
            anchors.fill: parent

            radius: root.sharedSurfaceRadius

            color: root.settings.popupColors.calendar.surface

            border.width:
                root.settings.surfaceOutlineEnabled
                ? root.settings.surfaceOutlineWidth
                : 0

            border.color:
                root.settings.popupColors.common.outline
        }

    // =================================
    // CALENDAR CONTENT
    // =================================

    MotionReveal {
        id: calendarContentReveal

        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "popup"

        // Calendar content.
        Column {
            anchors.fill: parent

            anchors.margins:
                root.settings.calendarContentPadding

        spacing: 8

            // ---------------------------------
            // HEADER: TIME AND DATE
            // ---------------------------------

            Item {
                width: parent.width
                height: 54

                Column {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 1

                    Text {
                        textFormat: Text.PlainText
                        text: Qt.formatDateTime(
                            systemClock.date,
                            root.settings.clockFormat
                        )

                        color: root.settings.popupColors.calendar.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: 30
                        font.weight: Font.Medium
                    }

                    Text {
                        textFormat: Text.PlainText
                        text: root.calendarLocale.toString(
                            systemClock.date,
                            "dddd, d MMMM yyyy"
                        )

                        color: root.settings.popupColors.calendar.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            // ---------------------------------
            // MONTH NAVIGATION
            // ---------------------------------

            Item {
                width: parent.width
                height: 34

                Text {
                    textFormat: Text.PlainText
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter

                    text: root.calendarLocale.toString(
                        new Date(
                            root.displayedYear,
                            root.displayedMonth,
                            1
                        ),
                        "MMMM yyyy"
                    )

                    color: root.settings.popupColors.calendar.text

                    font.family: root.settings.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.Medium
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 4

                    Rectangle {
                        width: 34
                        height: 34
                        radius: width / 2

                        color: previousHover.hovered
                            ? root.settings.popupColors.common.hover
                            : "transparent"

                        AdaptiveIcon {
                            settings: root.settings
                            tintColor: root.settings.popupColors.common.text
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            source: root.settings.controlCentreAssetIconSource("chevron-right")
                            rotation: 180
                        }

                        HoverHandler {
                            id: previousHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: root.changeMonth(-1)
                        }
                    }

                    Rectangle {
                        width: 34
                        height: 34
                        radius: width / 2

                        color: nextHover.hovered
                            ? root.settings.popupColors.common.hover
                            : "transparent"

                        AdaptiveIcon {
                            settings: root.settings
                            tintColor: root.settings.popupColors.common.text
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            source: root.settings.controlCentreAssetIconSource("chevron-right")
                        }

                        HoverHandler {
                            id: nextHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: root.changeMonth(1)
                        }
                    }
                }
            }

            // ---------------------------------
            // DAY NAMES
            // ---------------------------------

            DayOfWeekRow {
                x: root.weekColumnWidth
                width: parent.width - root.weekColumnWidth
                height: 24

                locale: root.gridLocale

                delegate: Text {
                    required property string shortName

                    text: shortName

                    color: root.settings.popupColors.calendar.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium

                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            // ---------------------------------
            // MONTH GRID
            // ---------------------------------

            Row {
                width: parent.width
                height: monthGrid.height

            // Week numbers (ISO), when chosen.
            WeekNumberColumn {
                visible: root.settings.calendarWeekNumbers

                width: root.weekColumnWidth
                height: monthGrid.height

                month: root.displayedMonth
                year: root.displayedYear
                locale: root.gridLocale

                delegate: Text {
                    required property int weekNumber

                    text: weekNumber
                    textFormat: Text.PlainText

                    color: root.settings.popupColors.calendar.secondaryText
                    opacity: 0.7

                    font.family: root.settings.fontFamily
                    font.pixelSize: 9

                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            MonthGrid {
                id: monthGrid

                width: parent.width - root.weekColumnWidth

                height:
                    root.settings.calendarCellSize * 6

                month: root.displayedMonth
                year: root.displayedYear

                locale: root.gridLocale

                delegate: Item {
                    id: dayDelegate

                    required property var model

                    Rectangle {
                        width: root.settings.calendarCellSize - 2
                        height: width

                        radius: width / 2

                        anchors.centerIn: parent

                        color: root.isSameDate(
                            dayDelegate.model.date,
                            root.selectedDate
                        )
                        ? root.settings.popupColors.calendar.selection
                        : dayDelegate.model.today
                        ? root.settings.popupColors.calendar.today
                        : "transparent"
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent

                        text: dayDelegate.model.day

                        color: root.isSameDate(
                            dayDelegate.model.date,
                            root.selectedDate
                        )
                        ? root.settings.popupColors.calendar.selectedText
                        : root.settings.popupColors.calendar.text

                        opacity:
                            dayDelegate.model.month === monthGrid.month
                            && dayDelegate.model.year === monthGrid.year
                            ? 1.0
                            : 0.35

                        font.family: root.settings.fontFamily
                        font.pixelSize: 12

                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                onClicked: (date) => root.selectDate(date)
            }
            }

            // ---------------------------------
            // FOOTER
            // ---------------------------------

            Item {
                width: parent.width
                height: 28

                Text {
                    textFormat: Text.PlainText
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter

                    text: root.calendarLocale.toString(
                        root.selectedDate,
                        "ddd, d MMM yyyy"
                    )

                    color: root.settings.popupColors.calendar.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11
                }

                Text {
                    textFormat: Text.PlainText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    text: "Today"

                    color: root.settings.popupColors.calendar.accent

                    font.family: root.settings.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium

                    HoverHandler {
                        id: todayHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: root.goToday()
                    }
                }
            }

            // ---------------------------------
            // WORLD CLOCKS
            // ---------------------------------

            Column {
                width: parent.width
                visible: root.settings.calendarWorldClockZones.length > 0
                topPadding: 2

                Repeater {
                    model: root.settings.calendarWorldClockZones

                    Item {
                        id: worldClock

                        required property string modelData

                        readonly property var offset: root.timeDate ? root.timeDate.offsets[modelData] : undefined
                        readonly property bool known: offset !== undefined && isFinite(offset)
                        readonly property date there: known ? TimeDate.zoneDate(systemClock.date, offset) : systemClock.date

                        width: parent.width
                        height: root.settings.calendarWorldClockRowHeight

                        Text {
                            anchors.left: parent.left
                            anchors.right: zoneTime.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter

                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            text: TimeDate.city(worldClock.modelData)
                                + (worldClock.known && root.timeDate
                                    ? "  ·  " + TimeDate.differenceLabel(worldClock.offset, root.timeDate.localOffset)
                                      + (TimeDate.dayLabel(systemClock.date, worldClock.there) !== "Today" ? ", " + TimeDate.dayLabel(systemClock.date, worldClock.there).toLowerCase() : "")
                                    : "")

                            color: root.settings.popupColors.calendar.secondaryText
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                        }

                        Text {
                            id: zoneTime

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter

                            textFormat: Text.PlainText
                            text: worldClock.known ? Qt.formatTime(worldClock.there, root.settings.clockFormat) : "…"

                            color: root.settings.popupColors.calendar.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }
    }
}
