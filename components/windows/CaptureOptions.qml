import QtQuick
import "../theme"
import "../data/Capture.js" as Capture

// The options of the screenshot bar: where it is saved, the timer, sound and
// what is remembered. Every choice is kept.
Item {
    id: root

    required property var settings
    required property var manager
    property real maximumHeight: 600

    signal folderRequested()

    readonly property var options: root.manager.options
    readonly property bool video: root.manager.mode.kind === "video"

    readonly property var rows: {
        const out = [{ heading: "Save to" }]

        for (const place of Capture.PLACES) {
            if (place.id === "other")
                out.push({ label: root.options.folder === "" ? "Other folder…" : root.options.folder, checked: root.options.place === "other",
                           set: root.options.folder === "" ? null : { place: "other" }, folder: root.options.folder === "" })
            else
                out.push({ label: place.id === "default" ? (root.video ? "Screen recordings folder" : "Screenshots folder") : place.label,
                           note: root.video ? place.note || "" : "", checked: root.options.place === place.id, set: { place: place.id } })
        }

        out.push({ heading: "Timer" })
        for (const seconds of Capture.TIMERS)
            out.push({ label: seconds === 0 ? "None" : seconds + " seconds", checked: root.options.timer === seconds, set: { timer: seconds } })

        if (root.video) {
            out.push({ heading: "Sound" })
            out.push({ label: "Microphone", checked: root.options.mic, set: { mic: !root.options.mic } })
            out.push({ label: "Sound of the computer", checked: root.options.system, set: { system: !root.options.system } })
        }

        out.push({ heading: "Also" })
        out.push({ label: "Show the pointer", checked: root.manager.pointerOption, note: root.video ? "" : "From the next time the bar opens",
                   set: root.video ? { videoCursor: !root.options.videoCursor } : { photoCursor: !root.options.photoCursor } })
        out.push({ label: "Remember the last selection", checked: root.options.remember, set: { remember: !root.options.remember } })
        out.push({ label: "Thumbnail in the corner", checked: root.options.thumbnail, set: { thumbnail: !root.options.thumbnail } })

        return out
    }

    width: 270
    height: Math.min(root.maximumHeight, column.implicitHeight + 12)

    ShellSurface {
        anchors.fill: parent
        settings: root.settings
        solid: root.settings.popupColors.common.surface
        radius: 16
        border.color: root.settings.islandColors.common.outlineVariant
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: wheel => wheel.accepted = true
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 6
        contentHeight: column.implicitHeight
        clip: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column

            width: parent.width

            Repeater {
                // By number: a changed option must not build the rows anew
                // under the pointer.
                model: root.rows.length

                Loader {
                    id: line

                    required property int index
                    readonly property var entry: root.rows[index] || ({})

                    width: column.width
                    sourceComponent: entry.heading !== undefined ? headingLine : choiceLine

                    Component {
                        id: headingLine

                        Text {
                            textFormat: Text.PlainText
                            leftPadding: 12
                            topPadding: line.index === 0 ? 4 : 8
                            bottomPadding: 4
                            text: line.entry.heading || ""
                            color: root.settings.islandColors.common.secondaryText
                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.textSize(11)
                            font.weight: Font.DemiBold
                        }
                    }

                    Component {
                        id: choiceLine

                        WindowMenuRow {
                            settings: root.settings
                            text: line.entry.label || ""
                            note: line.entry.note || ""
                            checked: line.entry.checked === true
                            onClicked: {
                                if (line.entry.folder)
                                    root.folderRequested()
                                else
                                    root.manager.set(line.entry.set)
                            }
                        }
                    }
                }
            }
        }
    }
}
