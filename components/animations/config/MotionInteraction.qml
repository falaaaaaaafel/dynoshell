import QtQuick

QtObject {
    property int hoverDuration: 75
    property int pressedDuration: 90
    property int selectionDuration: 120

    property real pressedScale: 0.985

    property int easing: Easing.OutCubic
}