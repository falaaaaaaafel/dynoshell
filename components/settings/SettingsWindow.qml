import QtQuick
import "../layout"
import "."
import "../theme"
import "../popup"
import "pages"

Item {
    id: root

    required property var settings
    required property var preferences

    // Optional: detected external programs (CapabilityManager).
    property var capabilities: null

    // Configuration page (reset, export / import, profiles).
    property var configManager: null
    property var keybindingsManager: null
    property var notificationManager: null
    property string appVersion: ""
    property string configDirectory: ""

    signal closeRequested()
    signal importRequested()

    property string currentPage: "general"

    // The loaded page (for tests).
    readonly property Item pageItem: pageLoader.item

    onCurrentPageChanged: {
        pageFlick.contentY = 0
    }

    readonly property var pages: [
        { id: "general", label: "General", icon: "general" },
        { id: "appearance", label: "Appearance", icon: "appearance" },
        { id: "idle", label: "Idle & Layout", icon: "layout" },
        { id: "animation", label: "Animation", icon: "animation" },
        { id: "popups", label: "Popups", icon: "popups" },
        { id: "shadow", label: "Shadows", icon: "shadow" },
        { id: "keybindings", label: "Keybindings", icon: "keybindings" },
        { id: "config", label: "Configuration", icon: "general" },
        { id: "about", label: "About", icon: "about" }
    ]
    readonly property real innerInset:
    root.settings.settingsWindowInset

    readonly property real mainSurfaceX:
        innerInset
        + root.settings.settingsSidebarWidth
        + root.settings.settingsWindowGap

    readonly property real mainContentX:
        mainSurfaceX
        + root.settings.settingsPageInset
    // =================================
    // BACKDROP
    // =================================

    Rectangle {
        anchors.fill: parent
        color: "#99000000"
    }

    MouseArea {
        anchors.fill: parent

        onClicked:
            root.closeRequested()
    }
    
    //Global Shadow
    GlobalShadow {
        anchors.fill: card

        shadowSettings:
            root.settings.shadowSettings

        cornerRadius:
            card.radius
    }
    // =================================
    // SETTINGS WINDOW
    // =================================

    GlobalShadow {
        anchors.fill: card

        z: 0

        shadowSettings:
            root.settings.shadowSettings

        cornerRadius:
            card.radius
    }

    Rectangle {
    id: card

    width:
        Math.min(
            920,
            Math.max(320, root.width - 48)
        )

    height:
        Math.min(
            660,
            Math.max(420, root.height - 48)
        )

    anchors.centerIn: parent

    radius:
        root.settings.settingsWindowRadius

    color:
        root.settings.popupColors.common.surfaceContainer
        
        Rectangle {
        id: mainSurface

        x: root.mainSurfaceX
        y: root.innerInset

        width:
            card.width
            - root.mainSurfaceX
            - root.innerInset

        height:
            card.height
            - root.innerInset * 2

        radius: root.settings.concentricRadius(
            card.radius,
            root.innerInset,
            width,
            height
        )

        color:
            root.settings.popupColors.common.surface
    }
        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        // =================================
        // SIDEBAR BACKGROUND
        // =================================

        Rectangle {
            id: sidebarSurface

            x: root.innerInset
            y: root.innerInset

            width: root.settings.settingsSidebarWidth
            height: card.height - root.innerInset * 2

            radius: root.settings.concentricRadius(
                card.radius,
                root.innerInset,
                width,
                height
            )

            color:
                root.settings.popupColors.common.surfaceContainerHigh
        }

        // =================================
        // SIDEBAR TITLE
        // =================================

        Text {
            textFormat: Text.PlainText
            x: root.innerInset + 14
            y: 25

            text: "DynoShell"

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            x: root.innerInset + 14
            y: 49

            text: "System Settings"

            color: root.settings.popupColors.common.secondaryText

            font.pixelSize: 10
        }

        // =================================
        // NAVIGATION
        // =================================

        Column {
            x: root.innerInset + 12
            y: 96
            width: root.settings.settingsSidebarWidth - 24

            spacing: 6

            Repeater {
                model: root.pages

                delegate: Rectangle {
                    required property var modelData

                    width: parent.width
                    height: 40

                    radius: 11

                    color:
                        root.currentPage === modelData.id
                        ? root.settings.popupColors.common.accentContainer
                        : "transparent"

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        spacing: 12

                        AdaptiveIcon {
                            width: 18
                            height: 18

                            anchors.verticalCenter: parent.verticalCenter

                            settings: root.settings

                            source:
                                root.settings.settingsIconSource(modelData.icon)

                            tintColor:
                                root.settings.popupColors.common.text

                            tintEnabled: true
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.verticalCenter: parent.verticalCenter

                            text: modelData.label

                            color: root.settings.popupColors.common.text

                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    MouseArea {
                        anchors.fill: parent

                        cursorShape: Qt.PointingHandCursor

                        onClicked:
                            root.currentPage = modelData.id
                    }
                }
            }
        }

        // =================================
        // MAIN HEADER
        // =================================

        Text {
            textFormat: Text.PlainText
            x: root.mainContentX
            y: 25

            text: "Settings"

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: 23
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText
            x: root.mainContentX
            y: 56

            text: "Customize your DynoShell experience."

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: 10
        }

        // =================================
        // CLOSE BUTTON
        // =================================

        Rectangle {
            width: 34
            height: 34

            radius: 17

            x:
                mainSurface.x
                + mainSurface.width
                - root.settings.settingsPageInset
                - width

            y: root.innerInset + 8

            color:
                closeHover.hovered
                ? root.settings.popupColors.common.hover
                : "transparent"

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                anchors.centerIn: parent

                text: "×"

                color: root.settings.popupColors.common.text
                font.pixelSize: 22
            }

            HoverHandler {
                id: closeHover
            }

            MouseArea {
                anchors.fill: parent

                cursorShape: Qt.PointingHandCursor

                onClicked:
                    root.closeRequested()
            }
        }

        // =================================
        // PAGE VIEWPORT
        // =================================

        Flickable {
            id: pageFlick

            x: root.mainContentX
            y: 96

            width:
                mainSurface.width
                - root.settings.settingsPageInset * 2

            height:
                mainSurface.height
                - (y - mainSurface.y)
                - root.settings.settingsPageInset

            clip: true

            contentWidth: width
            contentHeight: pageLoader.height

            boundsBehavior: Flickable.StopAtBounds

            Loader {
                id: pageLoader

                width: pageFlick.width

                height:
                    item
                    ? item.implicitHeight
                    : 0

                sourceComponent:
                    root.currentPage === "general"
                    ? generalPage

                    : root.currentPage === "appearance"
                    ? appearancePage

                    : root.currentPage === "idle"
                    ? idlePage

                    : root.currentPage === "animation"
                    ? animationPage

                    : root.currentPage === "popups"
                    ? popupPage

                    : root.currentPage === "shadow"
                    ? shadowPage

                    : root.currentPage === "keybindings"
                    ? keybindingsPage

                    : root.currentPage === "config"
                    ? configPage

                    : aboutPage
            }
        }

        // =================================
        // SETTINGS PAGE EDGE FADE
        // =================================

        EdgeFade {
            anchors.fill: pageFlick

            targetView: pageFlick

            surfaceColor:
                root.settings.popupColors.common.surface

            fadeSize: 32
            strength: 0.92

            z: 30
        }
    }

    // =================================
    // GENERAL PAGE
    // =================================

    Component {
        id: generalPage

        GeneralPage {
            settings: root.settings
            preferences: root.preferences
        }
    }

    // =================================
    // APPEARANCE PAGE
    // =================================

    Component {
        id: appearancePage

        AppearancePage {
            settings: root.settings
            preferences: root.preferences
        }
    }

    // =================================
    // IDLE & LAYOUT PAGE
    // =================================

    Component {
        id: idlePage

        IdlePage {
            settings: root.settings
            preferences: root.preferences
        }
    }

    // =================================
    // ANIMATION PAGE
    // =================================

    Component {
        id: animationPage

        AnimationPage {
            settings: root.settings
            preferences: root.preferences
        }
    }

    // =================================
    // POPUP PAGE
    // =================================

    Component {
        id: popupPage

        PopupPage {
            settings: root.settings
            preferences: root.preferences
            notificationManager: root.notificationManager
        }
    }

    // =================================
    // SHADOW PAGE
    // =================================

    Component {
        id: shadowPage

        ShadowPage {
            settings: root.settings
            preferences: root.preferences
        }
    }

    // =================================
    // ABOUT PAGE
    // =================================

    Component {
        id: keybindingsPage

        KeybindingsPage {
            settings: root.settings
            keybindingsManager: root.keybindingsManager
            configDirectory: root.configDirectory
        }
    }

    Component {
        id: configPage

        ConfigPage {
            settings: root.settings
            configManager: root.configManager
            configDirectory: root.configDirectory

            onImportRequested: root.importRequested()
        }
    }

    Component {
        id: aboutPage

        AboutPage {
            settings: root.settings
            capabilities: root.capabilities
            appVersion: root.appVersion
        }
    }
}