import QtQuick
import "../layout"
import "../data/Wallpaper.js" as Wallpaper

// Small pictures of a folder's wallpapers; click one to use it. Only
// `pageSize` thumbnails are made at a time ("Show more" adds the next ones),
// each decoded small, in the background, and not cached, so a big folder
// costs little.
Rectangle {
    id: root

    required property var settings

    property var images: []
    property string current: ""
    property int pageSize: 18
    property int shownCount: pageSize
    // For the window's search (the page names it).
    property string title: ""

    signal picked(string path)

    readonly property bool boxedByItself: true
    readonly property var colors: settings.popupColors.common
    readonly property real cellWidth: Math.floor((root.width - 16 - 2 * 10) / 3)
    readonly property real cellHeight: Math.round(root.cellWidth * 0.62)

    onImagesChanged: root.shownCount = root.pageSize

    width: parent ? parent.width : 400
    height: grid.height + (more.visible ? more.height + 10 : 0) + 16
    radius: 14
    color: root.colors.surfaceContainer
    border.width: 1
    border.color: root.colors.outlineVariant

    Flow {
        id: grid

        x: 8
        y: 8
        width: parent.width - 16
        spacing: 10

        Repeater {
            model: root.images.slice(0, root.shownCount)

            delegate: Rectangle {
                id: cell

                required property string modelData

                readonly property bool isCurrent: modelData === root.current

                width: root.cellWidth
                height: root.cellHeight
                radius: 10
                color: root.colors.surfaceContainerHigh
                border.width: cell.isCurrent ? 2 : 0
                border.color: root.colors.accent
                clip: true

                Accessible.role: Accessible.Button
                Accessible.name: Wallpaper.fileName(cell.modelData)

                Image {
                    anchors.fill: parent
                    anchors.margins: cell.isCurrent ? 3 : 0
                    asynchronous: true
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(Math.round(root.cellWidth * 1.5), Math.round(root.cellHeight * 1.5))
                    source: Wallpaper.fileUrl(cell.modelData)
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.width: area.containsMouse && !cell.isCurrent ? 2 : 0
                    border.color: root.colors.outline
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(cell.modelData)
                }
            }
        }
    }

    SettingsButton {
        id: more

        anchors.top: grid.bottom
        anchors.topMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.images.length > root.shownCount

        settings: root.settings
        label: "Show more (" + (root.images.length - root.shownCount) + ")"

        onClicked: root.shownCount += root.pageSize
    }
}
