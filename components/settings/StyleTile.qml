import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../layout"
import "../data/WindowPicture.js" as WindowPicture
import "../theme/ThemeTints.js" as ThemeTints

// One look for windows as a small picture to click (Settings > Windows, Styles;
// R70): two windows on a piece of wallpaper, with the look's own border,
// corners, shadow and see-through faces.
Rectangle {
    id: root

    required property var settings
    // The values of the look (WindowStyles.picture), and what theme colours are made from.
    required property var look
    property var context: ({})

    required property string name
    property string words: ""
    property bool selected: false
    // Its border colours run around the window.
    property bool turning: false

    // A look of the person's own can be taken away.
    property bool removable: false

    readonly property bool hovered: area.containsMouse || root.activeFocus

    signal picked()
    signal removed()

    readonly property var colors: root.settings.popupColors.common
    readonly property color accent: root.colors.accent
    readonly property real k: 0.42

    function number(key) {
        return root.look[key]
    }

    function shades(key) {
        return root.look[key].colours.map(text => {
            const c = Qt.color(ThemeTints.hexOf(text, root.context) || "#000000")
            return Qt.rgba(c.r, c.g, c.b, ThemeTints.opacityOf(text, root.context))
        })
    }

    height: 144
    radius: 12
    color: root.hovered ? Qt.tint(root.colors.surfaceContainerHigh, root.colors.hover) : root.colors.surfaceContainerHigh
    border.width: root.selected || root.activeFocus ? 2 : 0
    border.color: root.colors.accent

    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: root.name
    Accessible.description: root.words
    Accessible.checked: root.selected

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.picked()
            event.accepted = true
        }
    }

    component SmallWindow: Item {
        id: win

        property bool focused: false
        readonly property real edge: root.number("borderSize") > 0 ? Math.max(0.75, root.number("borderSize") * root.k) : 0
        readonly property real corner: Math.min(height / 2, root.number("rounding") * root.k)
        readonly property string body: WindowPicture.outline(0, 0, width, height, corner, root.number("roundingPower"))
        readonly property string frame: WindowPicture.outline(-edge, -edge, width + edge * 2, height + edge * 2, corner > 0 ? corner + edge : 0, root.number("roundingPower"))
        readonly property var border: root.look[focused ? "borderActive" : "borderInactive"]

        RectangularShadow {
            readonly property real reach: root.number("shadowRange") * root.k

            anchors.fill: parent
            offset.x: root.number("shadowX") * root.k
            offset.y: root.number("shadowY") * root.k
            visible: root.look.windowShadow
            radius: win.corner + win.edge
            blur: root.look.shadowSharp ? 0 : reach * 1.6
            spread: win.edge + (root.look.shadowSharp ? reach : reach * (0.5 - root.number("shadowPower") * 0.1))
            color: root.shades(win.focused ? "shadowColours" : "shadowColoursInactive")[0]
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // Paler than in Hyprland: there is no blur here behind the face.
            opacity: Math.pow(root.number(win.focused ? "activeOpacity" : "inactiveOpacity"), 2)
            ShapePath {
                strokeWidth: -1
                fillColor: root.settings.isDarkAppearance ? "#26262b" : "#fbfbfd"
                PathSvg { path: win.body }
            }
        }

        Column {
            x: Math.max(6, win.corner * 0.6)
            y: Math.max(7, win.corner * 0.6)
            spacing: 4
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    width: (win.width - 14) * [0.4, 0.8, 0.6][index]
                    height: 3
                    radius: 1.5
                    color: Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, index === 0 ? 0.4 : 0.16)
                }
            }
        }

        // The glow along the inside of the edge.
        Shape {
            anchors.fill: parent
            visible: root.look.windowGlow
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 4
                fillColor: "transparent"
                strokeColor: root.shades(win.focused ? "glowColours" : "glowColoursInactive")[0]
                PathSvg { path: WindowPicture.outline(2, 2, win.width - 4, win.height - 4, Math.max(0, win.corner - 2), root.number("roundingPower")) }
            }
        }

        WindowEdge {
            anchors.fill: parent
            visible: win.edge > 0
            frame: win.frame
            body: win.body
            shades: root.shades(win.focused ? "borderActive" : "borderInactive")
            angle: win.border.angle || 0
        }

        Shape {
            anchors.fill: parent
            visible: root.look.dimInactive && !win.focused
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: Qt.rgba(0, 0, 0, root.number("dimStrength"))
                PathSvg { path: win.body }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()
    }

    Rectangle {
        id: desk

        // The gaps of the look, on a small piece of the screen.
        readonly property real outer: root.number("gapsOut") * root.k
        readonly property real inner: root.number("gapsIn") * root.k

        x: 8
        y: 8
        width: parent.width - 16
        height: 78
        radius: 7
        clip: true
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(root.accent.r * 0.6 + 0.35, root.accent.g * 0.6 + 0.35, root.accent.b * 0.6 + 0.35, 1) }
            GradientStop { position: 1; color: Qt.rgba(root.accent.r * 0.55, root.accent.g * 0.5, root.accent.b * 0.65 + 0.1, 1) }
        }

        SmallWindow {
            focused: true
            x: desk.outer + edge
            y: desk.outer + edge
            width: desk.width * 0.58 - desk.outer - desk.inner - edge * 2
            height: desk.height - desk.outer * 2 - edge * 2
        }

        SmallWindow {
            x: desk.width * 0.58 + desk.inner + edge
            y: desk.outer + edge
            width: desk.width - x - desk.outer - edge
            height: desk.height - desk.outer * 2 - edge * 2
        }
    }

    Text {
        x: 10
        y: 91
        width: parent.width - 20 - (root.turning ? 16 : 0)
        textFormat: Text.PlainText
        text: root.name
        elide: Text.ElideRight
        color: root.colors.text
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }

    Text {
        x: 10
        y: 107
        width: parent.width - 20
        textFormat: Text.PlainText
        text: root.words
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        elide: Text.ElideRight
        lineHeight: 0.9
        color: root.colors.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(8)
    }

    AdaptiveIcon {
        visible: root.turning
        x: parent.width - width - 10
        y: 92
        width: 11
        height: 11
        settings: root.settings
        source: root.settings.settingsIconSource("repeat")
        tintColor: root.colors.secondaryText
    }

    SettingsIconButton {
        visible: root.removable
        x: parent.width - width - 10
        y: 10
        settings: root.settings
        icon: "trash"
        label: "Remove " + root.name
        danger: true
        onClicked: root.removed()
    }
}
