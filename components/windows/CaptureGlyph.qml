import QtQuick

// The pictures on the screenshot bar: a screen, a window or a dashed area, with
// a dot in the corner for the ones that record.
Item {
    id: root

    property string what: "screen"
    property bool records: false
    property color color: "white"
    // Under the dot, so that it stands clear of the frame.
    property color behind: "black"

    implicitWidth: 24
    implicitHeight: 18

    Rectangle {
        visible: root.what !== "area"
        anchors.fill: parent
        radius: 3.5
        color: "transparent"
        border.width: 1.5
        border.color: root.color
        antialiasing: true
    }

    // The title bar of a window.
    Rectangle {
        visible: root.what === "window"
        x: 1.5
        y: 1.5
        width: parent.width - 3
        height: 4
        color: root.color
        opacity: 0.85
    }

    Repeater {
        model: root.what === "area" ? 14 : 0

        // Four corners and dashes between them.
        Rectangle {
            required property int index

            readonly property bool flat: index < 8
            readonly property int step: flat ? index % 4 : (index - 8) % 3
            readonly property bool far: flat ? index >= 4 : index >= 11

            width: flat ? 3.6 : 1.5
            height: flat ? 1.5 : 3
            x: flat ? step * (root.width - width) / 3 : far ? root.width - width : 0
            y: flat ? (far ? root.height - height : 0) : 2.6 + step * (root.height - 5.2 - height) / 2
            radius: 0.7
            color: root.color
            antialiasing: true
        }
    }

    Rectangle {
        visible: root.records
        x: parent.width - 7
        y: parent.height - 7
        width: 12
        height: 12
        radius: 6
        color: root.behind

        Rectangle {
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: 4
            color: root.color
        }
    }
}
