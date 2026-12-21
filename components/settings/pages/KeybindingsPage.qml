import QtQuick
import ".."
import "../../data/Keybindings.js" as Keybindings

// Settings > Keyboard: one shortcut per shell action. Click a field and
// press the keys, or type e.g. SUPER+SHIFT+space and press Enter.
//
// A field always shows the stored shortcut (a Binding, restored whenever the
// field is not being edited). It used to be set by assignment after a capture,
// which silently removed the binding: Clear, Clear all and Use suggested then
// left stale text in the fields.
Column {
    id: root

    required property var settings
    required property var keybindingsManager
    required property string configDirectory

    width: parent ? parent.width : 400
    spacing: 12

    // Each shortcut is its own rounded box, so the Keyboard page that shows
    // this page draws no card behind it (see SettingsBoxedLists).
    readonly property bool drawsOwnRows: true

    // For tests.
    readonly property alias rows: rowRepeater

    // The person's own Hyprland shortcuts, for the clash question of a typed
    // shortcut (a capture reads them again).
    Component.onCompleted: root.keybindingsManager.readForeign()

    Text {
        textFormat: Text.PlainText
        width: parent.width

        text: "Shortcuts are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and re-applied after a reload while DynoShell runs. To have them without DynoShell running, add  pcall(dofile, \"" + root.configDirectory + "/keybinds.lua\")  to hyprland.lua (pcall keeps a missing file from breaking the config).\n\nClick a field and press the keys. While a field listens, Hyprland's own shortcuts are paused, so keys like SUPER+Q or SUPER+L reach the field instead of closing a window or locking the screen; Escape cancels. You can also type a shortcut, for example SUPER+SHIFT+space, and press Enter.\n\nA shortcut needs SUPER, CTRL or ALT. If another action or your own Hyprland config already uses the keys, DynoShell asks before it takes them."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
        wrapMode: Text.WordWrap
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        visible: root.keybindingsManager.status.length > 0

        text: root.keybindingsManager.status

        color:
            root.keybindingsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
        wrapMode: Text.WordWrap
    }

    // The question for a shortcut that is already used (the status line
    // above holds the text).
    Flow {
        objectName: "conflictActions"

        width: parent.width
        spacing: 8

        visible: root.keybindingsManager.pending !== null

        SettingsButton {
            objectName: "useAnywayButton"

            settings: root.settings
            label: "Use it anyway"
            prominent: true

            onClicked: root.keybindingsManager.confirmPending()
        }

        SettingsButton {
            objectName: "cancelConflictButton"

            settings: root.settings
            label: "Cancel"

            onClicked: root.keybindingsManager.cancelPending()
        }
    }

    // Shown while a field listens.
    Text {
        objectName: "captureHint"

        textFormat: Text.PlainText
        width: parent.width

        visible: root.keybindingsManager.captureId !== ""

        text:
            root.keybindingsManager.captureProblem !== ""
            ? root.keybindingsManager.captureProblem
            : root.keybindingsManager.capturePaused
              ? "Hyprland shortcuts are paused. Press the new shortcut, or Escape to cancel."
              : "Press the new shortcut, or Escape to cancel."

        color:
            root.keybindingsManager.captureProblem !== ""
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
        wrapMode: Text.WordWrap
    }

    Flow {
        width: parent.width
        spacing: 8

        SettingsButton {
            settings: root.settings
            label: "Use suggested"
            prominent: true

            onClicked: root.keybindingsManager.useSuggested()
        }

        SettingsButton {
            settings: root.settings
            label: "Clear all"
            danger: true

            onClicked: root.keybindingsManager.clearAll()
        }

        // Shown when Hyprland did not take a change (or did not answer).
        SettingsButton {
            objectName: "retryButton"

            settings: root.settings
            label: "Try again"
            visible: root.keybindingsManager.needsResync === true

            onClicked: root.keybindingsManager.retry()
        }
    }

    Repeater {
        id: rowRepeater

        model: root.keybindingsManager.actions

        delegate: Rectangle {
            id: row

            required property var modelData

            readonly property string current:
                root.keybindingsManager.bindings[modelData.id] || ""

            // For tests.
            readonly property alias fieldInput: input
            readonly property alias clearItem: clearButton

            width: root.width
            height: 44
            radius: 12

            color: root.settings.popupColors.common.surfaceContainerHigh

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: field.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                text: row.modelData.label

                color: root.settings.popupColors.common.text

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: root.settings.normalFontWeight

                elide: Text.ElideRight
            }

            Rectangle {
                id: field

                anchors.right: clearButton.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                width: 190
                height: 30
                radius: height / 2

                color: root.settings.popupColors.common.surfaceContainer

                border.width: input.activeFocus ? 2 : 1
                border.color:
                    input.activeFocus
                    ? root.settings.popupColors.common.accent
                    : root.settings.popupColors.common.outlineVariant

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    verticalAlignment: TextInput.AlignVCenter

                    // Set by the Binding below, never by assignment.
                    property bool edited: false

                    maximumLength: 40
                    selectByMouse: true
                    clip: true

                    color: root.settings.popupColors.common.text
                    selectionColor: root.settings.popupColors.common.accent

                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: root.settings.normalFontWeight

                    // The field shows the stored shortcut unless the user is
                    // typing in it (a focused field that was not typed in still
                    // follows Clear, Clear all and Use suggested).
                    Binding {
                        target: input
                        property: "text"
                        value: row.current
                        when: !input.edited
                    }

                    onTextEdited: input.edited = true

                    // Listening pauses Hyprland's shortcuts (see
                    // KeybindingsManager.beginCapture).
                    onActiveFocusChanged: {
                        if (input.activeFocus)
                            root.keybindingsManager.beginCapture(row.modelData.id)
                        else if (root.keybindingsManager.captureId === row.modelData.id)
                            root.keybindingsManager.endCapture()
                    }

                    Component.onDestruction: {
                        if (root.keybindingsManager.captureId === row.modelData.id)
                            root.keybindingsManager.endCapture()
                    }

                    // Escape in Hyprland, the watchdog or a reload ended it.
                    Connections {
                        target: root.keybindingsManager

                        function onCaptureEnded() {
                            if (!input.activeFocus)
                                return

                            input.edited = false
                            input.focus = false
                        }
                    }

                    // A modifier combination is captured as pressed. One
                    // combination ends the capture; the field then shows what
                    // was stored (or the old shortcut when it was refused, with
                    // the reason in the status line).
                    Keys.onPressed: event => {
                        const spec = Keybindings.specFromQtKey(
                            event.key,
                            event.modifiers
                        )

                        // Only a combination with SUPER, CTRL or ALT is a
                        // capture. Everything else is typing (a "+" arrives
                        // as Shift+"=", a capital letter as Shift+letter).
                        if (spec === "" || !Keybindings.hasCommandModifier(spec))
                            return

                        event.accepted = true

                        input.edited = false
                        root.keybindingsManager.setBinding(row.modelData.id, spec)
                        input.focus = false
                    }

                    // Escape cancels editing this field; it must not reach the
                    // window-wide Escape shortcut that closes Settings.
                    Keys.onShortcutOverride: event => {
                        if (event.key === Qt.Key_Escape)
                            event.accepted = true
                    }

                    Keys.onEscapePressed: {
                        input.edited = false
                        input.focus = false
                    }

                    // Typed text is committed with Enter or on focus loss, and
                    // only when it was really typed (a capture is not a typing).
                    onEditingFinished: {
                        if (!input.edited)
                            return

                        // Read the text first: clearing `edited` lets the
                        // Binding put the stored shortcut back at once.
                        const typed = input.text

                        input.edited = false
                        root.keybindingsManager.setBinding(row.modelData.id, typed)
                        input.focus = false
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.fill: parent

                        visible: input.text.length === 0 && !input.activeFocus

                        verticalAlignment: Text.AlignVCenter

                        text: "Not set"

                        color: root.settings.popupColors.common.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: root.settings.normalFontWeight
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.fill: parent

                        visible: input.text.length === 0 && input.activeFocus

                        verticalAlignment: Text.AlignVCenter

                        text: "Press keys…"

                        color: root.settings.popupColors.common.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: root.settings.normalFontWeight
                    }
                }
            }

            SettingsButton {
                id: clearButton

                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: "Clear"
                enabled: row.current !== ""

                onClicked: root.keybindingsManager.setBinding(row.modelData.id, "")
            }
        }
    }
}
