import QtQuick

// Stub of SplitParser: never receives data in tests. `text` and
// `streamFinished` exist so FakeSystem can treat it like a collector.
QtObject {
    property string text: ""
    signal read(string data)
    signal streamFinished()
}
