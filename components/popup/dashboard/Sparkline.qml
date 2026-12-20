import QtQuick

// Small area chart for a rolling history. Scale is 0..maxValue (or the peak
// of the data, never below `floor`, when maxValue is 0). Colours are passed in
// so the caller's palette (dark/light) decides.
Canvas {
    id: root

    property var values: []

    property real maxValue: 100
    property real floor: 1

    property color lineColor: "#ffffff"
    property color fillColor: Qt.rgba(1, 1, 1, 0.15)

    property int pointCount: 30

    readonly property real scaleMax: {
        if (root.maxValue > 0)
            return root.maxValue

        let peak = root.floor
        for (let i = 0; i < root.values.length; ++i)
            peak = Math.max(peak, root.values[i])
        return peak
    }

    onValuesChanged: requestPaint()
    onLineColorChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()

        const data = root.values
        if (!data || data.length < 2 || width <= 0 || height <= 0)
            return

        const step = width / Math.max(1, root.pointCount - 1)
        const startX = width - (data.length - 1) * step
        const inset = 2

        function yOf(v) {
            const f = Math.max(0, Math.min(1, v / root.scaleMax))
            return height - inset - f * (height - inset * 2)
        }

        ctx.beginPath()
        ctx.moveTo(startX, height)
        for (let i = 0; i < data.length; ++i)
            ctx.lineTo(startX + i * step, yOf(data[i]))
        ctx.lineTo(startX + (data.length - 1) * step, height)
        ctx.closePath()
        // The fill fades from the colour at the top of the chart to nothing.
        const gradient = ctx.createLinearGradient(0, 0, 0, height)
        gradient.addColorStop(0, root.fillColor)
        gradient.addColorStop(1, Qt.rgba(root.fillColor.r, root.fillColor.g, root.fillColor.b, 0))
        ctx.fillStyle = gradient
        ctx.fill()

        ctx.beginPath()
        for (let j = 0; j < data.length; ++j) {
            const x = startX + j * step
            const y = yOf(data[j])
            if (j === 0)
                ctx.moveTo(x, y)
            else
                ctx.lineTo(x, y)
        }
        ctx.lineWidth = 2
        ctx.lineJoin = "round"
        ctx.lineCap = "round"
        ctx.strokeStyle = root.lineColor
        ctx.stroke()
    }
}
