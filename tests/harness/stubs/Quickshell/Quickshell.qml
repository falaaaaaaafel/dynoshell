pragma Singleton
import QtQuick
QtObject {
    function env(name) { return name === "HOME" ? "/tmp" : "" }
    function iconPath(name, fallback) { return "" }
    function shellPath(p) { return "/tmp/" + p }
}
