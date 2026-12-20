import QtQuick

// A short text (digits) centred by the ink of its glyphs, not by the font's
// line box. A plain centred Text sits a little high because the line box
// reserves room below the baseline; this places the visible glyphs exactly in
// the middle of the parent.
Item {
    id: root

    property alias text: label.text
    property alias color: label.color
    property alias font: label.font

    // The ink box of the current text, relative to the baseline origin.
    readonly property rect inkRect: metrics.tightBoundingRect(label.text)
    readonly property alias label: label

    anchors.fill: parent

    FontMetrics {
        id: metrics
        font: label.font
    }

    Text {
        id: label

        textFormat: Text.PlainText

        // Baseline origin of the text is (x, y + baselineOffset).
        x: Math.round(root.width / 2 - (root.inkRect.x + root.inkRect.width / 2))
        y: Math.round(root.height / 2 - (label.baselineOffset + root.inkRect.y + root.inkRect.height / 2))
    }
}
