import QtQuick
import ".."
import "../../data/Capture.js" as Capture

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    readonly property var capture: Capture.parseOptions(root.preferences.captureJson)

    function setCapture(changes) {
        root.preferences.captureJson = Capture.withOptions(root.preferences.captureJson, changes)
    }

    PageStage {
        settings: root.settings
        mode: "controlcentre"
        on: root.preferences.controlCentreMediaLarge
    }

    SettingsSection {
        settings: root.settings
        heading: "Media"
        icon: "media"
    }

    SettingsToggle {
        settings: root.settings

        title: "Large media card"
        icon: "artwork"
        description: "Show the track artwork as a blurred, darkened background."

        value: root.preferences.controlCentreMediaLarge

        onValueEdited: value =>
            root.preferences.controlCentreMediaLarge = value
    }

    SettingsSection {
        settings: root.settings
        heading: "Stay awake"
        icon: "timer"
    }

    SettingsChoice {
        settings: root.settings

        title: "Caffeine turns itself off after"
        icon: "timer"
        options: [
            { value: "0", label: "Never" },
            { value: "30", label: "30 min" },
            { value: "60", label: "1 hour" },
            { value: "120", label: "2 hours" }
        ]

        value: String(root.preferences.caffeineAutoStopMinutes)

        onValueEdited: nextValue =>
            root.preferences.caffeineAutoStopMinutes = Number(nextValue)
    }

    SettingsSection {
        settings: root.settings
        heading: "Screenshots and recordings"
        icon: "region"
    }

    SettingsToggle {
        settings: root.settings

        title: "Thumbnail in the corner"
        icon: "artwork"
        description: "Shows what was captured for five seconds. Click it to draw on a photo or trim a recording, drag it into an app, or right-click it."

        value: root.capture.thumbnail

        onValueEdited: value => root.setCapture({ thumbnail: value })
    }

    SettingsTextField {
        settings: root.settings

        title: "Other folder"
        icon: "file"
        description: "A folder of your own for the screenshot bar, chosen there under Options > Save to. Leave it empty for the usual folders."
        placeholder: "~/Captures"
        maximumLength: 1024
        value: root.capture.folder

        onValueEdited: value => {
            const folder = value.trim()
            root.setCapture(Capture.folderOk(folder) ? { folder: folder, place: "other" }
                : { folder: "", place: root.capture.place === "other" ? "default" : root.capture.place })
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Clipboard"
        icon: "layers"
    }

    SettingsToggle {
        settings: root.settings

        title: "Paste right away"
        icon: "text"
        description: "Picking an item of the clipboard history or an emoji closes the popup and pastes it into the active window. With Shift it is only copied."

        value: root.preferences.clipboardPasteEnabled

        onValueEdited: value =>
            root.preferences.clipboardPasteEnabled = value
    }

    SettingsSection {
        settings: root.settings
        heading: "Privacy"
        icon: "shield"
    }

    SettingsToggle {
        settings: root.settings

        title: "Record clipboard history"
        icon: "layers"
        description: "Keeps what you copy (text, images, and where files and folders are) in the Input popup. Password-manager copies are skipped. Turn off to stop recording; existing history stays until you clear it."

        value: root.preferences.clipboardRecordingEnabled

        onValueEdited: value =>
            root.preferences.clipboardRecordingEnabled = value
    }
}
