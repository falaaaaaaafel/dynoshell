import QtQuick
import "../data/ConfigSchema.js" as ConfigSchema
import "../data/ConfigStore.js" as ConfigStore

// Applies the pure ConfigStore logic to the live preferences object (the
// JsonAdapter in shell.qml): validation of what was loaded, reset to
// defaults, export/import and profiles. File access stays in shell.qml.
QtObject {
    id: root

    // The JsonAdapter (or any object with the schema's properties).
    required property var preferences

    property string status: ""
    property bool statusIsError: false

    // Emitted with the text to be written to the export file.
    signal exportReady(string text)

    readonly property var profileNames:
        ConfigStore.profileNames(root.preferences.profilesJson)

    function report(message, isError) {
        root.status = message
        root.statusIsError = Boolean(isError)
    }

    function currentValues() {
        const values = {}

        for (const entry of ConfigSchema.SCHEMA)
            values[entry.k] = root.preferences[entry.k]

        return values
    }

    // Writes only what changed; every write is picked up by the debounced save.
    function apply(values) {
        const changed = ConfigStore.changedValues(root.currentValues(), values)

        for (const key in changed)
            root.preferences[key] = changed[key]

        return Object.keys(changed).length
    }

    // After the file was loaded: migrate old versions, fix invalid values.
    function normalizeLoaded() {
        const migrated = ConfigStore.migrate(
            root.currentValues(),
            root.preferences.schemaVersion
        )

        const checked = ConfigStore.validate(ConfigSchema.SCHEMA, migrated.values)
        const fixed = root.apply(checked.values)

        if (root.preferences.schemaVersion !== ConfigStore.SCHEMA_VERSION)
            root.preferences.schemaVersion = ConfigStore.SCHEMA_VERSION

        for (const problem of checked.problems)
            console.warn("[Config]", problem)

        if (fixed > 0)
            root.report("Corrected " + fixed + " invalid setting(s) in the settings file.", false)

        return fixed
    }

    function resetToDefaults() {
        const values = ConfigStore.defaults(ConfigSchema.SCHEMA)

        // Saved profiles are the user's own data; keep them.
        delete values.profilesJson

        const count = root.apply(values)

        root.report("Settings reset to defaults (" + count + " changed).", false)
    }

    function exportNow() {
        root.exportReady(
            ConfigStore.exportText(root.currentValues(), ConfigSchema.SCHEMA)
        )
    }

    function importText(text) {
        const result = ConfigStore.importText(text, ConfigSchema.SCHEMA)

        if (!result.ok) {
            root.report(result.error, true)
            return false
        }

        // An import never replaces the user's saved profiles.
        delete result.values.profilesJson

        const count = root.apply(result.values)

        root.report(
            "Imported " + count + " changed setting(s)"
            + (result.problems.length > 0
                ? ", " + result.problems.length + " problem(s) were corrected."
                : "."),
            false
        )

        return true
    }

    function saveProfile(name) {
        const result = ConfigStore.saveProfile(
            root.preferences.profilesJson,
            name,
            root.currentValues(),
            ConfigSchema.SCHEMA
        )

        if (!result.ok) {
            root.report(result.error, true)
            return false
        }

        root.preferences.profilesJson = result.text
        root.report("Profile \"" + String(name).trim() + "\" saved.", false)

        return true
    }

    function applyProfile(name) {
        const result = ConfigStore.profileForApply(
            root.preferences.profilesJson,
            name,
            ConfigSchema.SCHEMA
        )

        if (!result.ok) {
            root.report(result.error, true)
            return false
        }

        const count = root.apply(result.values)

        root.report("Profile \"" + name + "\" applied (" + count + " changed).", false)

        return true
    }

    function deleteProfile(name) {
        root.preferences.profilesJson =
            ConfigStore.deleteProfile(root.preferences.profilesJson, name)

        root.report("Profile \"" + name + "\" deleted.", false)
    }
}
