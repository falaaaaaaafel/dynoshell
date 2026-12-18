import QtQuick

QtObject {
    property int transitionDuration: 120
    property int revealDuration: 90

    property real revealScale: 0.965
    property real revealOffsetY: 3

    property int easing: Easing.OutCubic
}