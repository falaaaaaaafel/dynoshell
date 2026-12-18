pragma Singleton
import QtQuick
import Quickshell.Io
QtObject {
    function env(name) { return name === "HOME" ? "/tmp" : "" }
    function iconPath(name, fallback) { return "" }
    function shellPath(p) { return "/tmp/" + p }
    function execDetached(command) { FakeSystem.log.push("exec:" + command.join(" ")) }
}
