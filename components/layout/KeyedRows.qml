import QtQuick

// The model of a list whose rows hold something being edited (R70). A
// Repeater builds every row anew when its array or number changes, and a
// half-typed text, an open group or a slider being dragged is gone; with this
// model only the rows that come or go are built or removed.
//
// `keys` are texts, each once; a row gets its own as `key`.
ListModel {
    id: root

    property var keys: []

    onKeysChanged: root.sync()
    Component.onCompleted: root.sync()

    // The keys the rows have now: asking the ListModel is slow in a long list.
    property var shown: []

    function sync() {
        const wanted = new Set(root.keys)
        const shown = root.shown

        for (let i = shown.length - 1; i >= 0; i--)
            if (!wanted.has(shown[i])) {
                shown.splice(i, 1)
                root.remove(i)
            }

        root.keys.forEach((key, i) => {
            if (shown[i] === key)
                return

            const at = shown.indexOf(key, i)

            if (at < 0) {
                shown.splice(i, 0, key)
                root.insert(i, { key: key })
            } else {
                shown.splice(at, 1)
                shown.splice(i, 0, key)
                root.move(at, i, 1)
            }
        })
    }
}
