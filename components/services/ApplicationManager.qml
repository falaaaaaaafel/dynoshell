import QtQuick

QtObject {
    id: root

    property string lastError: ""
    property var lastLaunchedEntry: null

    signal applicationLaunched(var entry)
    signal launchFailed(string message)

    function launch(entry) {
        if (!entry || typeof entry.execute !== "function") {
            root.lastError = "The selected desktop entry cannot be launched."
            root.launchFailed(root.lastError)
            return false
        }

        try {
            entry.execute()
            root.lastLaunchedEntry = entry
            root.lastError = ""
            root.applicationLaunched(entry)
            return true
        } catch (error) {
            root.lastError = String(error && error.message || error)
            root.launchFailed(root.lastError)
            console.warn("[ApplicationManager]", root.lastError)
            return false
        }
    }
}
