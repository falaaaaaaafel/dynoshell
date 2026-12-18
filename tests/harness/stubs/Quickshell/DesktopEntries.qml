pragma Singleton
import QtQuick
QtObject {
    property var applications: ({ values: [] })
    signal applicationsChanged2()
}
