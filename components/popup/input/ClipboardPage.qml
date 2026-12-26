
import QtQuick
import "../../layout"
import ".."
import "../../theme"

Item {
    id: page

    required property var controller

    anchors.fill: parent

    visible: controller.selectedTab === "clipboard"

    // =================================
    // PUBLIC SEARCH FOCUS
    // =================================

    function focusSearch() {
        if (
            !controller.active
            || controller.selectedTab !== "clipboard"
            || controller.layoutPickerOpen
        ) {
            return
        }

        clipboardSearchInput.forceActiveFocus()
    }

    // =================================
    // SELECTION
    // =================================

    // The pointer and the arrow keys share one selected row, by its id.
    readonly property var items: controller.filteredClipboardItems
    readonly property var keys: page.items.map(item => item.id)
    readonly property var entries: {
        const byId = {}
        page.items.forEach(item => byId[item.id] = item)
        return byId
    }

    property string selectedKey: ""
    // Where the selected row was: the one that takes its place is next.
    property int selectedIndex: 0

    onKeysChanged: {
        const at = page.keys.indexOf(page.selectedKey)
        page.select(at >= 0 ? at : page.selectedIndex)
    }

    function select(index) {
        page.selectedIndex = Math.max(0, Math.min(page.keys.length - 1, index))
        page.selectedKey = page.keys.length > 0 ? page.keys[page.selectedIndex] : ""
    }

    function step(by) {
        listPointer.keysLed = true
        page.select(page.selectedIndex + by)
        clipboardListView.positionViewAtIndex(page.selectedIndex, ListView.Contain)
        clipboardListView.atTop = clipboardListView.atYBeginning
    }

    function pick(key, copyOnly) {
        controller.inputManager.clipboard.pick(page.entries[key], copyOnly)
    }

    function tapped(row, position, copyOnly) {
        if (row.isDelete(position))
            controller.inputManager.deleteClipboardItem(row.key)
        else
            page.pick(row.key, copyOnly)
    }

    function toTop() {
        clipboardListView.atTop = true
        clipboardListView.positionViewAtBeginning()
        page.select(0)
    }

    // It opens at the newest item.
    readonly property bool onShow: controller.active && controller.selectedTab === "clipboard"
    onOnShowChanged: if (page.onShow) { listPointer.keysLed = true; page.toTop() }

    // CLIPBOARD CONTENT
    Column {
        anchors.fill: parent

        spacing: 10

        // Heading
        Item {
            width: parent.width
            height: 34

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                spacing: 2

                Text {
                    textFormat: Text.PlainText
                    text: "Clipboard"
                    color: controller.settings.islandColors.input.text
                    font.family: controller.settings.fontFamily
                    font.pixelSize: 17
                    font.weight: Font.Medium
                }

                Text {
                    textFormat: Text.PlainText
                    text: controller.inputManager.clipboard.notice
                        || controller.inputManager.clipboardItems.length + " saved items"

                    color: controller.noticeColor

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 11
                }
            }

            SmoothRectangle {

                width: 48
                height: 26

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                radius: controller.cardRadius
                smoothness: controller.settings.cornerSmoothness

                color: clearHover.hovered
                    ? controller.settings.islandColors.input.hover
                    : "transparent"

                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent

                    text: "Clear"

                    color: controller.settings.islandColors.input.accent

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 11
                }

                HoverHandler {
                    id: clearHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: controller.inputManager.clearClipboardHistory()
                }
            }
        }

        // Search
        SmoothRectangle {
            width: parent.width
            height: 34

            radius: controller.cardRadius
            smoothness: controller.settings.cornerSmoothness

            color: controller.settings.islandColors.input.card

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10

                    spacing: 7

                    Item {
                        width: controller.settings.inputPopupSearchIconSize
                        height: parent.height

                        AdaptiveIcon {
                            settings: controller.settings

                            anchors.centerIn: parent

                            width: controller.settings.inputPopupSearchIconSize
                            height: controller.settings.inputPopupSearchIconSize

                            source: controller.settings.inputIconSource("search")

                            tintColor: controller.settings.islandColors.input.secondaryText

                        }
                    }
                            
                    Item {
                        width: 1
                        height: 1
                    }

                    TextInput {
                        id: clipboardSearchInput


                        selectionColor: controller.settings.islandColors.input.accent
                        selectedTextColor: controller.settings.textOnAccentColor

                        activeFocusOnPress: true
                        selectByMouse: true
                        cursorVisible: activeFocus

                        width: parent.width - 25
                        height: parent.height

                        text: controller.clipboardSearch

                        color: controller.settings.islandColors.input.text

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11

                        verticalAlignment: TextInput.AlignVCenter

                        onTextChanged:
                        controller.clipboardSearch = text

                        Keys.onPressed: event => {
                            const steps = { [Qt.Key_Up]: -1, [Qt.Key_Down]: 1, [Qt.Key_PageUp]: -5, [Qt.Key_PageDown]: 5 }

                            if (steps[event.key] !== undefined)
                                page.step(steps[event.key])
                            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                page.pick(page.selectedKey, (event.modifiers & Qt.ShiftModifier) !== 0)
                            else
                                return

                            event.accepted = true
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.fill: parent

                            text: "Search clipboard"

                            color: controller.settings.islandColors.input.secondaryText

                            font: clipboardSearchInput.font

                            verticalAlignment: Text.AlignVCenter

                            visible: clipboardSearchInput.text.length === 0
                        }
                    }
                }
            }

            // Clipboard history
            Item {
                width: parent.width
                height: parent.height - 92

                ListView {
                    id: clipboardListView

                    layer.enabled: clipboardListViewEdgeMask.active
                    layer.effect: clipboardListViewEdgeMask.effect

                    anchors.fill: parent

                    spacing: 6
                    clip: true

                    // Only the rows that come or go are built: a list that is read
                    // again leaves the others, and the pointer on them, alone.
                    model: KeyedRows { keys: page.keys }

                    // A new item at the top comes into view when the top was shown.
                    property bool atTop: true
                    onMovementEnded: atTop = atYBeginning
                    onCountChanged: if (atTop) Qt.callLater(positionViewAtBeginning)
                    onContentYChanged: listPointer.follow()

                    // Another search starts at the top.
                    Connections {
                        target: controller

                        function onClipboardSearchChanged() {
                            listPointer.keysLed = true
                            Qt.callLater(page.toTop)
                        }
                    }

                    delegate: ClipboardRow {
                        id: row

                        width: clipboardListView.width
                        controller: page.controller
                        entry: page.entries[key] || null
                        selected: key === page.selectedKey
                        shown: page.onShow

                        TapHandler {
                            acceptedModifiers: Qt.NoModifier
                            onTapped: eventPoint => page.tapped(row, eventPoint.position, false)
                        }

                        // Only copied.
                        TapHandler {
                            acceptedModifiers: Qt.ShiftModifier
                            onTapped: eventPoint => page.tapped(row, eventPoint.position, true)
                        }
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent

                        visible:
                            controller.filteredClipboardItems.length === 0
                            && !controller.inputManager.clipboardLoading

                        text: controller.inputManager.clipboardError
                            || "No clipboard items"

                        color: controller.settings.islandColors.input.secondaryText

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11
                    }
                }

                // One handler for the whole list: the gaps between the rows and a row
                // that is replaced do not end the hover. A list that moves under
                // the pointer because of the arrow keys does not select.
                HoverHandler {
                    id: listPointer

                    property bool keysLed: true
                    property point last: Qt.point(-1, -1)

                    cursorShape: Qt.PointingHandCursor

                    // Coming in, or a popup that opens under it, is no movement.
                    onHoveredChanged: last = Qt.point(point.scenePosition.x, point.scenePosition.y)
                    onPointChanged: {
                        const at = point.scenePosition
                        if (!hovered || (at.x === last.x && at.y === last.y))
                            return
                        last = Qt.point(at.x, at.y)
                        keysLed = false
                        follow()
                    }

                    function follow() {
                        if (keysLed || !hovered)
                            return
                        const at = clipboardListView.indexAt(point.position.x, point.position.y + clipboardListView.contentY)
                        if (at >= 0)
                            page.select(at)
                    }
                }

                // Alpha mask (R57): dissolves into any background, unlike the old
                // painted strips of one surface colour.
                ScrollEdgeMask {
                    id: clipboardListViewEdgeMask

                    view: clipboardListView
                    fadeSize: controller.settings.inputPopupEdgeFadeSize
                    strength: controller.settings.inputPopupEdgeFadeStrength
                }
            }
        }
}    

