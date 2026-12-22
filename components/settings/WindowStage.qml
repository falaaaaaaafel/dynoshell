import QtQuick
import "../layout"

// The picture at the top of the Windows tabs (R53): a small desktop with
// tiled windows drawn with the gaps, border, rounding, dimming and layout
// that are set now. play() acts a change out once (a new window arrives in
// the chosen animation style), then everything rests.
Rectangle {
    id: root

    required property var settings

    // What the settings say now.
    property int gapsIn: 5
    property int gapsOut: 20
    property int borderSize: 1
    property int rounding: 0
    property bool accentBorder: false
    property bool shadow: true
    property bool dim: false
    property real dimStrength: 0.5
    property real inactiveOpacity: 1
    property string layout: "dwindle"
    property string masterOrientation: "left"
    property real masterSize: 0.55
    property string animation: "hyprland"
    property int speed: 5
    // A floating window in the middle (Window rules tab).
    property bool floating: false

    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: root.settings.popupColors.common
    readonly property bool motionOn: root.settings.motion.global.motionEnabled
    readonly property color accent: root.colors.accent

    width: parent ? parent.width : 400
    height: 170
    radius: 18
    clip: true
    // The shared backdrop (R56) paints the face; the border stays on top.
    color: "transparent"
    border.width: 1
    border.color: root.colors.outlineVariant

    StageBackdrop {
        z: -1
        anchors.fill: parent
        settings: root.settings
        radius: root.radius
    }

    // The desktop: a screen inside the card, scaled down 1:4.
    readonly property real k: 0.25
    property real arrive: 1

    function play() {
        arriveScene.stop()
        root.arrive = 1
        if (!root.motionOn || !root.visible || root.animation === "off")
            return
        arriveScene.start()
    }

    SequentialAnimation {
        id: arriveScene
        PropertyAction { target: root; property: "arrive"; value: 0 }
        PauseAnimation { duration: 120 }
        NumberAnimation {
            target: root; property: "arrive"; to: 1
            duration: Math.round(2400 / Math.max(1, root.speed))
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        id: screen

        x: 18
        y: 16
        width: parent.width - 36 - 40
        height: parent.height - 32
        radius: 10
        clip: true
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.30) }
            GradientStop { position: 1; color: Qt.rgba(root.accent.r * 0.4, root.accent.g * 0.4, root.accent.b * 0.6, 0.45) }
        }

        readonly property real outer: Math.max(2, root.gapsOut * root.k * 1.6)
        readonly property real inner: Math.max(1, root.gapsIn * root.k * 1.6)

        // The tiles: [x, y, w, h] in 0..1 of the usable area.
        readonly property var tiles: {
            if (root.layout === "master") {
                const m = root.masterSize
                const o = root.masterOrientation
                if (o === "right") return [[1 - m, 0, m, 1], [0, 0, 1 - m, 0.5], [0, 0.5, 1 - m, 0.5]]
                if (o === "top") return [[0, 0, 1, m], [0, m, 0.5, 1 - m], [0.5, m, 0.5, 1 - m]]
                if (o === "bottom") return [[0, 1 - m, 1, m], [0, 0, 0.5, 1 - m], [0.5, 0, 0.5, 1 - m]]
                if (o === "center") return [[(1 - m) / 2, 0, m, 1], [0, 0, (1 - m) / 2, 1], [(1 + m) / 2, 0, (1 - m) / 2, 1]]
                return [[0, 0, m, 1], [m, 0, 1 - m, 0.5], [m, 0.5, 1 - m, 0.5]]
            }
            return [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]]
        }

        Repeater {
            model: screen.tiles.length

            Rectangle {
                id: tile

                required property int index

                readonly property var t: screen.tiles[index]
                readonly property bool focused: index === 0
                readonly property bool newest: index === screen.tiles.length - 1
                readonly property real areaW: screen.width - screen.outer * 2
                readonly property real areaH: screen.height - screen.outer * 2
                readonly property real baseX: screen.outer + t[0] * areaW + (t[0] > 0 ? screen.inner / 2 : 0)
                readonly property real baseY: screen.outer + t[1] * areaH + (t[1] > 0 ? screen.inner / 2 : 0)
                readonly property real baseW: t[2] * areaW - (t[0] > 0 ? screen.inner / 2 : 0) - (t[0] + t[2] < 0.999 ? screen.inner / 2 : 0)
                readonly property real baseH: t[3] * areaH - (t[1] > 0 ? screen.inner / 2 : 0) - (t[1] + t[3] < 0.999 ? screen.inner / 2 : 0)

                // How the newest window arrives.
                readonly property real a: newest ? root.arrive : 1
                readonly property string style: root.animation

                x: baseX + (style === "slide" ? (1 - a) * screen.width * 0.5 : 0)
                y: baseY + (style === "gnomed" ? (1 - a) * baseH * 0.5 : 0)
                width: baseW
                height: baseH
                scale: style === "popin" || style === "hyprland" ? 0.8 + 0.2 * a : 1
                transform: Scale {
                    origin.y: tile.height / 2
                    yScale: tile.style === "gnomed" ? Math.max(0.05, tile.a) : 1
                }
                opacity: (style === "fade" || style === "popin" || style === "hyprland" || style === "gnomed" ? a : 1)
                    * (focused ? 1 : root.inactiveOpacity)

                radius: root.rounding * root.k * 1.6
                antialiasing: true
                color: root.settings.isDarkAppearance ? "#26262b" : "#fbfbfd"
                border.width: Math.max(root.borderSize > 0 ? 1 : 0, root.borderSize * root.k * 1.6)
                border.color: focused
                    ? (root.accentBorder ? root.accent : Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, 0.55))
                    : Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, 0.18)

                // Title bar dots and lines, so it reads as a window.
                Row {
                    x: 6
                    y: 5
                    spacing: 3
                    Repeater {
                        model: 3
                        Rectangle { width: 4; height: 4; radius: 2; color: Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, 0.35) }
                    }
                }

                Column {
                    x: 6
                    y: 14
                    spacing: 3
                    Repeater {
                        model: Math.max(0, Math.floor((tile.height - 18) / 7))
                        Rectangle {
                            required property int index
                            width: (tile.width - 12) * (index % 3 === 2 ? 0.55 : 0.85)
                            height: 3
                            radius: 1.5
                            color: Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, 0.12)
                        }
                    }
                }

                // Dim on the windows without focus.
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    visible: root.dim && !tile.focused
                    color: Qt.rgba(0, 0, 0, root.dimStrength)
                }
            }
        }

        // A floating window over the tiles (Window rules tab).
        Rectangle {
            visible: root.floating
            width: screen.width * 0.36
            height: screen.height * 0.5
            x: (screen.width - width) / 2
            y: (screen.height - height) / 2 + (1 - root.arrive) * 12
            opacity: root.arrive
            radius: root.rounding * root.k * 1.6 + 2
            color: root.settings.isDarkAppearance ? "#303038" : "#ffffff"
            border.width: 1
            border.color: root.accent

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: "Floating"
                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }
        }
    }

    // Play: acts the current settings out once.
    Rectangle {
        visible: root.motionOn
        width: 28
        height: 28
        radius: 14
        x: root.width - width - 12
        y: root.height - height - 12
        color: playArea.containsMouse ? root.colors.accent : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.85)

        AdaptiveIcon {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 1
            width: 12
            height: 12
            settings: root.settings
            source: root.settings.controlCentreAssetIconSource("play")
            tintColor: root.colors.textOnAccent
        }

        MouseArea {
            id: playArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.play()
        }
    }

    // A change acts itself out once (several changes at once play once).
    Timer {
        id: changed
        interval: 0
        onTriggered: root.play()
    }

    onGapsInChanged: changed.restart()
    onGapsOutChanged: changed.restart()
    onBorderSizeChanged: changed.restart()
    onRoundingChanged: changed.restart()
    onLayoutChanged: changed.restart()
    onMasterOrientationChanged: changed.restart()
    onAnimationChanged: changed.restart()
    onSpeedChanged: changed.restart()
    onFloatingChanged: changed.restart()
}
