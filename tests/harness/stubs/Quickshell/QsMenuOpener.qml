import QtQuick

// Stub of Quickshell's QsMenuOpener: the children of a stand-in menu handle
// are its `entries` list.
QtObject {
    property var menu: null
    readonly property var children: ({ values: menu && menu.entries ? menu.entries : [] })
}
