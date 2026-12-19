import QtQuick
import ".."
import "../../data/NotificationModel.js" as NotificationModel

Column {
    id: root

    required property var settings
    required property var preferences
    property var notificationManager: null

    width: parent ? parent.width : 400
    spacing: 18

    // Applications that can be muted: the ones already muted plus the ones
    // seen in the notification history.
    readonly property var knownApps: root.notificationManager
        ? NotificationModel.knownApps(
            root.notificationManager.mutedAppsText,
            root.notificationManager.notifications
        )
        : []

    SettingsSection {
        settings: root.settings
        heading: "Banners"
        description: "Notifications appear as banners from the Island."
    }

    SettingsToggle {
        settings: root.settings

        title: "Hide Mako's own banners"
        description: "Stops each notification appearing twice. Needs the dynoshell mode in your Mako config (docs/MAKO.md)."

        value: root.preferences.notificationSuppressDaemonBanners

        onValueEdited: value =>
            root.preferences.notificationSuppressDaemonBanners = value
    }

    Column {
        id: makoConfigBox

        width: parent.width
        spacing: 8
        visible: root.notificationManager !== null

        // Checked each time this page opens.
        onVisibleChanged: if (visible && root.notificationManager) root.notificationManager.checkMakoConfig()

        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.WordWrap

            readonly property string state:
                root.notificationManager ? root.notificationManager.makoConfigState : "unknown"

            text: state === "ok"
                ? "Mako config: ready (dynoshell and do-not-disturb modes found)."
                : state === "missing"
                  ? "Mako config: the dynoshell mode is missing, so Mako still draws a second banner."
                  : state === "nofile"
                    ? "Mako config: no file found, so Mako still draws a second banner."
                    : "Mako config: checking..."

            color: state === "ok"
                ? root.settings.popupColors.common.secondaryText
                : root.settings.popupColors.common.error

            font.family: root.settings.fontFamily
            font.pixelSize: 11
        }

        SettingsButton {
            settings: root.settings

            label: "Add to Mako config"
            prominent: true

            visible: root.notificationManager
                && root.notificationManager.makoConfigState !== "ok"
                && root.notificationManager.makoConfigState !== "unknown"

            onClicked: root.notificationManager.installMakoConfig()
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.WordWrap

            visible: text !== ""
            text: root.notificationManager ? root.notificationManager.makoConfigMessage : ""

            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 10
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Quiet hours"
    }

    SettingsToggle {
        settings: root.settings

        title: "Do Not Disturb schedule"
        description: "Turn Do Not Disturb on and off automatically. Do Not Disturb you switched on yourself is left alone when the window ends."

        value: root.preferences.dndScheduleEnabled

        onValueEdited: value =>
            root.preferences.dndScheduleEnabled = value
    }

    SettingsTextField {
        settings: root.settings

        title: "Schedule starts at"
        description: "24-hour time, e.g. 22:00."
        placeholder: "22:00"
        maximumLength: 5

        value: root.preferences.dndScheduleStart

        onValueEdited: nextValue =>
            root.preferences.dndScheduleStart = nextValue
    }

    SettingsTextField {
        settings: root.settings

        title: "Schedule ends at"
        description: "If this is earlier than the start, the window crosses midnight."
        placeholder: "07:00"
        maximumLength: 5

        value: root.preferences.dndScheduleEnd

        onValueEdited: nextValue =>
            root.preferences.dndScheduleEnd = nextValue
    }

    SettingsSection {
        settings: root.settings
        heading: "Muted apps"
        description: "A muted app raises no banner. Its notifications are still kept in the list."
        visible: root.notificationManager !== null
    }

    Text {
        visible: root.notificationManager !== null && root.knownApps.length === 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "No apps have sent a notification yet. They appear here after the first one."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Repeater {
        model: root.knownApps

        SettingsToggle {
            required property var modelData

            settings: root.settings

            title: modelData.name
            value: modelData.muted

            onValueEdited: root.notificationManager.toggleMuteApp(modelData.name)
        }
    }
}
