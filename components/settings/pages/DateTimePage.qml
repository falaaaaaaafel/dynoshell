import QtQuick
import ".."

// Settings > Date & Time: how the clock is written.
Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    SettingsSection {
        settings: root.settings
        heading: "Clock"
        icon: "clock"
        description: "Applies to every clock: the idle Island, the pill module and the calendar."
    }

    SettingsChoice {
        settings: root.settings

        title: "Clock separator"
        icon: "text"
        options: [
            { value: ".", label: "12.15" },
            { value: ":", label: "12:15" }
        ]

        value: root.preferences.clockSeparator

        onValueEdited: nextValue =>
            root.preferences.clockSeparator = nextValue
    }
}
