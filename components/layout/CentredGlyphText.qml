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

        // Baseline origin of the text is (x, y + baselineOffset). Placed
        // exactly, not rounded: rounding to whole logical pixels left the
        // digits up to half a pixel off (more on a 1.25 display scale, where
        // a logical pixel is not a screen pixel); Qt Quick's own text
        // renderer draws glyphs cleanly at any position.
        x: root.width / 2 - (root.inkRect.x + root.inkRect.width / 2)
        y: root.height / 2 - (label.baselineOffset + root.inkRect.y + root.inkRect.height / 2)
    }
}
