import QtQuick

// Dims the whole island surface behind a popup dialog (R57): edge to edge,
// with the surface's own rounded corners. A plain fill only covered the
// popup's clipped area, a square box short of the island's edges. While
// the dim shows, the popup's viewport stops clipping so it can reach them.
Rectangle {
    id: root

    // The PopupViewport this sits in (the first ancestor with a surface).
    readonly property Item viewport: {
        let item = root.parent

        while (item && item.surfaceItem === undefined)
            item = item.parent

        return item
    }

    readonly property Item surface: root.viewport ? root.viewport.surfaceItem : null

    readonly property bool showing: root.visible && root.opacity > 0

    // The surface's corner in the parent's coordinates. Nothing moves while
    // a dialog is up; the size and showing reads make it measure again.
    readonly property point origin: {
        if (!root.surface || !root.parent)
            return Qt.point(0, 0)

        root.surface.width
        root.surface.height
        root.parent.width
        root.parent.height
        root.showing

        return root.parent.mapFromItem(root.surface, 0, 0)
    }

    x: root.surface ? root.origin.x : 0
    y: root.surface ? root.origin.y : 0
    width: root.surface ? root.surface.width : (root.parent ? root.parent.width : 0)
    height: root.surface ? root.surface.height : (root.parent ? root.parent.height : 0)
    radius: root.surface ? root.surface.radius : 0

    antialiasing: true

    Binding {
        target: root.viewport
        property: "dialogShown"
        value: true
        when: root.viewport !== null && root.showing
        restoreMode: Binding.RestoreBindingOrValue
    }
}
