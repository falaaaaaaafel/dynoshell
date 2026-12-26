import QtQuick
import QtQuick.Effects
import "../../data/ClipboardItems.js" as ClipboardItems
import "../../data/Wallpaper.js" as Wallpaper
import "../../layout"
import "../../theme"

// One entry of the clipboard history: a picture of it or an icon, what it is,
// and a delete button while it is the selected one.
SmoothRectangle {
    id: root

    required property var controller
    required property string key
    property var entry: null
    property bool selected: false
    // On show in an open popup: only then a picture or files are looked up.
    property bool shown: false

    readonly property var clipboard: controller.inputManager.clipboard
    readonly property var detail: clipboard.details[root.key] || null
    readonly property var files: root.detail && root.detail.files && root.detail.files.length > 0 ? root.detail.files : null
    readonly property bool missing: root.files !== null && root.files.every(file => !file.there)

    readonly property string picturePath: {
        if (!root.detail)
            return ""
        if (root.detail.picture)
            return root.detail.picture
        return root.files && root.files.length === 1 && root.files[0].picture ? root.files[0].path : ""
    }

    readonly property string iconName: !root.entry ? "text"
        : root.entry.kind === "image" ? "image"
        : root.entry.kind !== "files" ? "text"
        : root.files && root.files.some(file => file.folder) ? "folder" : "file"

    readonly property string title: !root.entry ? ""
        : root.files ? ClipboardItems.filesTitle(root.files) : root.entry.title
    readonly property string subtitle: !root.entry ? ""
        : root.files ? ClipboardItems.filesSubtitle(root.files, clipboard.homeDirectory) : root.entry.subtitle

    // Whether a click there means the delete button.
    function isDelete(position) {
        return root.selected && position.x >= deleteButton.x - 4
    }

    function look() {
        if (root.shown)
            root.clipboard.want(root.entry)
    }

    onShownChanged: Qt.callLater(root.look)
    Component.onCompleted: Qt.callLater(root.look)
    Component.onDestruction: root.clipboard.unwant(root.key)

    height: 55

    radius: controller.cardRadius
    smoothness: controller.settings.cornerSmoothness

    color: root.selected
        ? controller.settings.islandColors.input.hover
        : controller.settings.islandColors.input.card

    Accessible.role: Accessible.ListItem
    Accessible.name: root.title + ", " + root.subtitle
    Accessible.selected: root.selected

    SmoothRectangle {
        id: tile

        x: 10
        width: root.picturePath !== "" ? 56 : 34
        height: root.picturePath !== "" ? 39 : 34
        anchors.verticalCenter: parent.verticalCenter

        // Concentric with its row (the gap to the row's edge).
        radius: controller.settings.rowRadius(root.radius, (root.height - height) / 2)
        smoothness: controller.settings.cornerSmoothness

        color: controller.settings.islandColors.input.hover
        opacity: root.missing ? 0.5 : 1

        AdaptiveIcon {
            settings: controller.settings

            anchors.centerIn: parent
            visible: !pictureLoader.ready

            width: 18
            height: 18

            source: root.iconName === "file"
                ? controller.settings.settingsIconSource("file")
                : controller.settings.inputIconSource(root.iconName)

            tintColor: controller.settings.islandColors.input.secondaryText
        }

        // Most rows have no picture.
        Loader {
            id: pictureLoader

            readonly property bool ready: item !== null && item.ready

            anchors.fill: parent
            active: root.picturePath !== ""

            sourceComponent: Item {
                readonly property bool ready: picture.status === Image.Ready

                Image {
                    id: picture

                    anchors.fill: parent
                    visible: false
                    asynchronous: true
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(168, 117)
                    source: Wallpaper.fileUrl(root.picturePath)
                }

                // Rounded, as in WallpaperGrid.
                Item {
                    id: pictureMask

                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    layer.smooth: true

                    Rectangle {
                        anchors.fill: parent
                        radius: tile.radius
                    }
                }

                MultiEffect {
                    anchors.fill: parent
                    visible: picture.status === Image.Ready
                    source: picture
                    maskEnabled: true
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    maskSource: pictureMask
                }
            }
        }
    }

    Column {
        anchors.left: tile.right
        anchors.leftMargin: 9
        anchors.right: parent.right
        // Room for the delete button.
        anchors.rightMargin: 42
        anchors.verticalCenter: parent.verticalCenter

        spacing: 3

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.title

            color: controller.settings.islandColors.input.text
            opacity: root.missing ? 0.6 : 1

            font.family: controller.settings.fontFamily
            font.pixelSize: 11

            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            maximumLineCount: 1
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.subtitle

            color: controller.settings.islandColors.input.secondaryText

            font.family: controller.settings.fontFamily
            font.pixelSize: 10

            elide: Text.ElideMiddle
        }
    }

    Item {
        id: deleteButton
        objectName: "clipboardDelete"

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        width: 26
        height: 26

        visible: root.selected

        Accessible.role: Accessible.Button
        Accessible.name: "Delete from the history"

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: controller.settings.islandColors.input.accent
            opacity: deleteHover.hovered ? 0.22 : 0
        }

        AdaptiveIcon {
            settings: controller.settings

            anchors.centerIn: parent

            width: 14
            height: 14

            source: controller.settings.inputIconSource("trash")

            tintColor: controller.settings.islandColors.input.secondaryText
        }

        HoverHandler { id: deleteHover }
    }
}
