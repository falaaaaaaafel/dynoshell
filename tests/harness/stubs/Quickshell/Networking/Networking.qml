pragma Singleton
import QtQuick
QtObject {
    property var devices: ({ values: [] })
    property bool wifiEnabled: false
    property int backend: 0
}
