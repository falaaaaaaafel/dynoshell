import QtQuick
import QtQuick.Effects
import "../theme"
import "../data/LockMotion.js" as LockMotion
import "../data/LockScreen.js" as LockScreen
import "../theme/idle/IdlePalette.js" as IdlePalette

// Everything one lock surface shows. It draws `manager.phase` and sends the
// password to `manager.submit`; it decides nothing itself.
//
// All motion comes from two numbers, `t` (lock) and `u` (unlock), turned into
// one frame by LockMotion.js. With `animate` false the caller sets them (used
// by tests and renders to show any moment of the animation).
Item {
    id: root

    required property var settings
    required property var manager

    property var mediaManager: null
    property var powerManager: null
    property var connectivityManager: null

    property date now: new Date()

    // The Island pill is drawn on the Island's screen only.
    property bool showIsland: false

    // What lies behind the blur (a still copy of the desktop on a real lock).
    property Component backdrop: null

    // The copy of the desktop is there. A backdrop without `hasContent` (a
    // test or render picture) counts as there at once.
    readonly property bool backdropReady:
        backdropLoader.item !== null
        && (backdropLoader.item.hasContent === undefined || backdropLoader.item.hasContent === true)

    // How long the lock animation waits for the copy before it starts over
    // the plain background. The copy normally arrives a frame or two after
    // the lock surface first shows; starting before it made the screen flash
    // dark and then show the sharp desktop again.
    property int backdropWaitMs: 300

    property bool animate: true
    property real t: 0
    property real u: 0

    // Progress of the shake after a wrong password (0 = none).
    property real shakeProgress: 1

    // Power action waiting for confirmation ("" = none).
    property string confirmAction: ""

    readonly property var frame: LockMotion.frame(t, u)
    // Resting Island and where it was when the lock started.
    readonly property var island: manager.islandGeometry
    readonly property var islandFrom:
        manager.islandStart && manager.islandStart.w > 0 ? manager.islandStart : island
    // The lock shrinks from where the Island was; the unlock grows back into
    // its resting shape.
    readonly property var pill:
        LockMotion.pillRect(u > 0 ? island : islandFrom, island, frame.pill)
    readonly property string fontFamily: settings.fontFamily
    readonly property bool hasIsland:
        showIsland && island && island.w > 0 && island.h > 0

    readonly property alias passwordField: field

    // For tests.
    readonly property alias backdropLayerItem: backdropLayer
    readonly property alias fallbackBackground: fallbackItem
    readonly property alias islandCover: islandCoverItem
    readonly property alias pillShadow: pillShadowItem
    readonly property alias islandPillItem: islandPill

    // =================================
    // FOLLOWING THE PHASE
    // =================================

    // The lock animation starts once the copy of the desktop is there (or
    // after backdropWaitMs without it). Until then t stays 0: the surface is
    // see-through, and only the pill is drawn, exactly over the Island.
    property bool introStarted: false
    readonly property bool introReady: root.backdropReady || backdropWait.expired

    function startIntro() {
        if (!root.animate || root.introStarted || !root.introReady)
            return

        const phase = root.manager.phase

        if (phase !== "locking" && phase !== "locked" && phase !== "checking")
            return

        root.introStarted = true
        root.u = 0

        // Animated only while locking; a surface that appears while already
        // locked (a screen plugged in) shows the locked screen at once.
        if (phase === "locking" && root.manager.lockMs > 1) {
            root.t = 0
            lockAnimation.restart()
        } else {
            root.t = 1
        }
    }

    onIntroReadyChanged: root.startIntro()

    Timer {
        id: backdropWait

        property bool expired: false

        interval: Math.max(1, root.backdropWaitMs)
        repeat: false

        onTriggered: expired = true
    }

    function followPhase(initial) {
        if (!root.animate)
            return

        const phase = root.manager.phase

        if (phase === "locking" || phase === "locked" || phase === "checking") {
            if (initial) {
                root.u = 0
                root.t = 0
                backdropWait.restart()
            }

            if (!root.introStarted)
                root.startIntro()
            else if (phase !== "locking" && !lockAnimation.running)
                root.t = 1
        } else if (phase === "unlocking") {
            root.confirmAction = ""
            root.introStarted = true
            backdropWait.stop()
            lockAnimation.stop()
            root.t = 1
            unlockAnimation.restart()
        }

        if (LockScreen.acceptsInput(phase) && root.confirmAction === "")
            field.focusInput()
    }

    Component.onCompleted: followPhase(true)

    Connections {
        target: root.manager

        function onPhaseChanged() {
            root.followPhase(false)
        }

        function onFailuresChanged() {
            if (root.manager.failures > 0 && root.animate)
                shakeAnimation.restart()
            field.focusInput()
        }
    }

    NumberAnimation {
        id: lockAnimation

        target: root
        property: "t"
        from: 0
        to: 1
        duration: Math.max(1, root.manager.lockMs)
    }

    NumberAnimation {
        id: unlockAnimation

        target: root
        property: "u"
        from: 0
        to: 1
        duration: Math.max(1, root.manager.unlockMs)
    }

    NumberAnimation {
        id: shakeAnimation

        target: root
        property: "shakeProgress"
        from: 0
        to: 1
        duration: root.manager.motionEnabled ? LockMotion.SHAKE_MS : 1
    }

    // =================================
    // BACKDROP
    // =================================

    // Shown only if the desktop copy did not come in time (or never comes).
    // While the lock waits for it, nothing is drawn here: the surface is
    // see-through, so the compositor keeps showing the desktop (or its own
    // black) instead of a dark flash.
    Rectangle {
        id: fallbackItem

        anchors.fill: parent

        visible: !root.backdropReady && (root.introReady || !root.animate)

        gradient: Gradient {
            GradientStop { position: 0; color: "#2B3240" }
            GradientStop { position: 1; color: "#12151C" }
        }
    }

    Item {
        id: backdropLayer

        anchors.fill: parent

        scale: root.frame.backdropScale

        // Always on while the lock screen exists. Switching the layer on and
        // off as the blur starts and ends rebuilt the effect mid-animation,
        // which could leave a frame without the backdrop (a flicker).
        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root.frame.blur
            blurMax: 64
            saturation: 0.15 * root.frame.blur
        }

        Loader {
            id: backdropLoader

            anchors.fill: parent
            sourceComponent: root.backdrop
        }

        // The copy of the desktop still shows the Island and its shadow, which
        // would stay as a dark smudge under the blur and show again as the
        // blur clears on unlock. Both are covered with the strip of desktop
        // just above the Island, stretched down, so the blur blends it away.
        // The cover reaches as far as the shadow does (Settings > Appearance).
        ShaderEffectSource {
            id: islandCoverItem

            x: root.islandFrom.x - root.shadowSide
            y: 0
            width: root.islandFrom.w + root.shadowSide * 2
            height: root.islandFrom.y + root.islandFrom.h + root.shadowBelow

            visible: root.hasIsland && root.islandFrom.y >= 2 && backdropLoader.item !== null

            sourceItem: backdropLoader.item
            sourceRect: Qt.rect(x, 0, width, Math.max(1, root.islandFrom.y - 2))
        }
    }

    Rectangle {
        anchors.fill: parent

        color: "black"
        opacity: 0.24 * root.frame.blur
    }

    // A click on empty space gives the keyboard back to the password field.
    MouseArea {
        anchors.fill: parent

        onClicked: {
            if (root.confirmAction !== "")
                root.confirmAction = ""
            field.focusInput()
        }
    }

    // =================================
    // STATUS (top right)
    // =================================

    LockStatusBar {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 14
        anchors.rightMargin: 20

        settings: root.settings
        powerManager: root.powerManager
        connectivityManager: root.connectivityManager
        fontFamily: root.fontFamily

        opacity: root.frame.chrome
        visible: opacity > 0.001
    }

    // =================================
    // DATE, CLOCK AND NOW PLAYING
    // =================================

    Column {
        id: clockGroup

        anchors.horizontalCenter: parent.horizontalCenter

        y: root.height * 0.085 + root.frame.clockY

        spacing: 0

        opacity: root.frame.clockOpacity
        scale: root.frame.clockScale
        transformOrigin: Item.Top
        visible: opacity > 0.001

        Text {
            textFormat: Text.PlainText

            anchors.horizontalCenter: parent.horizontalCenter

            text: LockScreen.dateText(root.now)
            color: Qt.rgba(1, 1, 1, 0.9)

            font.family: root.fontFamily
            font.pixelSize: Math.round(Math.max(18, Math.min(28, root.height * 0.024)))
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText

            anchors.horizontalCenter: parent.horizontalCenter

            text: Qt.formatTime(root.now, root.settings.clockFormat)
            color: Qt.rgba(1, 1, 1, 0.94)

            font.family: root.fontFamily
            font.pixelSize: Math.round(Math.max(78, Math.min(160, root.height * 0.14)))
            font.weight: Font.Bold
            font.letterSpacing: -2
        }

        Item {
            width: 1
            height: media.hasTrack ? 18 : 0
        }

        LockMediaCard {
            id: media

            anchors.horizontalCenter: parent.horizontalCenter

            settings: root.settings
            mediaManager: root.mediaManager
            fontFamily: root.fontFamily

            visible: hasTrack
        }
    }

    // =================================
    // USER AND PASSWORD
    // =================================

    Column {
        id: lowerGroup

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: powerRow.top
        anchors.bottomMargin: Math.max(40, root.height * 0.07)

        spacing: 10

        opacity: root.frame.lowerOpacity * (root.confirmAction !== "" ? 0.35 : 1)
        visible: root.frame.lowerOpacity > 0.001

        transform: Translate { y: root.frame.lowerY }

        LockAvatar {
            anchors.horizontalCenter: parent.horizontalCenter

            diameter: 72
            name: root.manager.fullName
            source: root.manager.avatarSource
            fontFamily: root.fontFamily
        }

        Text {
            textFormat: Text.PlainText

            anchors.horizontalCenter: parent.horizontalCenter

            text: root.manager.fullName
            color: "white"

            font.family: root.fontFamily
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }

        LockPasswordField {
            id: field

            anchors.horizontalCenter: parent.horizontalCenter

            settings: root.settings
            fontFamily: root.fontFamily

            acceptsInput: root.manager.acceptsInput && root.confirmAction === ""
            checking: root.manager.phase === "checking"
            placeholderText: LockScreen.placeholder(root.manager.prompt)

            transform: Translate { x: LockMotion.shakeOffset(root.shakeProgress) }

            onSubmitted: text => root.manager.submit(text)

            // Escape also closes the confirmation of a power action.
            onEscapePressed: root.confirmAction = ""
        }

        Text {
            textFormat: Text.PlainText

            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(360, root.width - 40)

            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap

            // Keeps its line so the field does not jump when a message appears.
            text: root.manager.message !== "" ? root.manager.message : " "
            color: root.manager.messageIsError ? "#FFC4BF" : Qt.rgba(1, 1, 1, 0.8)

            font.family: root.fontFamily
            font.pixelSize: 12
        }
    }

    // =================================
    // SLEEP / RESTART / SHUT DOWN
    // =================================

    LockPowerButtons {
        id: powerRow

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.max(26, root.height * 0.04)

        settings: root.settings
        fontFamily: root.fontFamily

        opacity: root.frame.chrome
        visible: opacity > 0.001
        enabled: root.manager.phase === "locked" || root.manager.phase === "checking"

        onRequested: action => root.confirmAction = action
    }

    // Confirmation of a power action.
    Rectangle {
        id: confirmCard

        readonly property var action: LockScreen.powerAction(root.confirmAction)

        anchors.centerIn: parent

        width: 300
        height: confirmColumn.implicitHeight + 36

        visible: action !== null
        radius: 22
        color: Qt.rgba(0.12, 0.12, 0.14, 0.82)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        // Swallow clicks so they do not reach the backdrop.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: confirmColumn

            anchors.centerIn: parent
            width: parent.width - 36

            spacing: 16

            Text {
                textFormat: Text.PlainText

                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap

                text: confirmCard.action ? confirmCard.action.title : ""
                color: "white"

                font.family: root.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10

                Repeater {
                    model: [
                        { id: "cancel", label: "Cancel" },
                        { id: "confirm", label: confirmCard.action ? confirmCard.action.confirm : "" }
                    ]

                    Rectangle {
                        id: choice

                        required property var modelData

                        width: 118
                        height: 32
                        radius: 16

                        color: modelData.id === "confirm"
                            ? Qt.rgba(1, 1, 1, choiceArea.containsMouse ? 0.92 : 0.84)
                            : Qt.rgba(1, 1, 1, choiceArea.containsMouse ? 0.24 : 0.16)

                        Text {
                            textFormat: Text.PlainText

                            anchors.centerIn: parent

                            text: choice.modelData.label
                            color: choice.modelData.id === "confirm" ? "#111114" : "white"

                            font.family: root.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: choiceArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                const action = root.confirmAction
                                root.confirmAction = ""

                                if (choice.modelData.id === "confirm")
                                    root.manager.runPowerAction(action)

                                field.focusInput()
                            }
                        }
                    }
                }
            }
        }
    }

    // =================================
    // THE ISLAND AS A LOCK PILL
    // =================================

    // The lock screen is always dark, so the pill always takes the Island's
    // dark colours (in light mode the Island is light, which made a white pill
    // here). While it morphs it blends from the Island's own colours, so the
    // light Island does not flip to dark in one frame.
    readonly property var pillPalette: IdlePalette.getIdlePalette(settings.accentThemeId, "dark")
    readonly property color pillDarkSurface: pillPalette.surface
    readonly property color pillDarkOutline: pillPalette.outline
    readonly property color pillDarkSymbol: pillPalette.clock
    readonly property real pillTone: Math.max(0, Math.min(1, frame.pill))

    // How far the Island's shadow reaches past its sides and below it, plus
    // two pixels for its soft edge (the same sum as IslandSettings'
    // shadowBottomExtent). With the shadow off, only the edge.
    readonly property var shadowStyle: settings.shadowSettings
    readonly property real shadowReach:
        shadowStyle && shadowStyle.enabled ? Math.max(0, shadowStyle.blur + shadowStyle.spread) : 0
    readonly property real shadowSide:
        shadowReach + (shadowStyle && shadowStyle.enabled ? Math.abs(shadowStyle.offsetX) : 0) + 2
    readonly property real shadowBelow:
        shadowReach + (shadowStyle && shadowStyle.enabled ? Math.max(0, shadowStyle.offsetY) : 0) + 2

    function mixColor(from, to, amount) {
        return Qt.rgba(from.r + (to.r - from.r) * amount,
                       from.g + (to.g - from.g) * amount,
                       from.b + (to.b - from.b) * amount,
                       from.a + (to.a - from.a) * amount)
    }

    readonly property color pillSurface: mixColor(settings.idleColors.surfaceColor, pillDarkSurface, pillTone)
    readonly property color pillOutline: mixColor(settings.idleColors.outlineColor, pillDarkOutline, pillTone)
    readonly property color pillSymbol: mixColor(settings.idleColors.clockColor, pillDarkSymbol, pillTone)

    // The pill casts the Island's own shadow, so where it takes the Island's
    // place (as the lock starts and as the unlock ends) it looks exactly like
    // the Island, and the copy's shadow can be covered without a jump.
    GlobalShadow {
        id: pillShadowItem

        visible: root.hasIsland && root.shadowStyle !== undefined && root.shadowStyle !== null
                 && root.shadowStyle.enabled

        x: islandPill.x
        y: islandPill.y
        width: islandPill.width
        height: islandPill.height

        shadowSettings: root.shadowStyle
        cornerRadius: islandPill.radius
    }

    Rectangle {
        id: islandPill

        visible: root.hasIsland

        x: root.pill.x
        y: root.pill.y
        width: root.pill.w
        height: root.pill.h
        radius: root.pill.r

        color: root.pillSurface
        border.width: 1
        border.color: root.pillOutline

        clip: true

        // The Island as it looked (its clock and logo) fades out while it
        // turns into the lock pill.
        ShaderEffectSource {
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2
            width: root.islandFrom.w
            height: root.islandFrom.h

            visible: opacity > 0.001 && root.u === 0 && backdropLoader.item !== null
            opacity: root.frame.islandContent

            sourceItem: backdropLoader.item
            sourceRect: Qt.rect(root.islandFrom.x, root.islandFrom.y, root.islandFrom.w, root.islandFrom.h)
            live: visible
        }

        LockPadlock {
            anchors.centerIn: parent

            size: Math.round(root.island.h * 0.5)
            closed: root.frame.shackle
            color: root.pillSymbol
            holeColor: root.pillSurface

            opacity: root.frame.padlock
            scale: root.frame.padlockScale
        }
    }
}
