
import QtQuick
import QtQuick.Effects
import "../../layout"

Item {
    id: root

    required property var settings
    required property var manager

    property real sharedSurfaceRadius:
        settings.controlCentreRadius

    height: settings.controlCentreMediaHeight

    // Both sizes draw the artwork as a blurred, darkened, rounded card
    // background with the content on top. The large card additionally uses a
    // bigger thumbnail and stacks its content.
    readonly property bool large: settings.controlCentreMediaLarge

    // For tests (geometry of the parts).
    readonly property alias artworkItem: artworkFrame
    readonly property alias infoItem: information
    readonly property alias controlsItem: playbackControls
    readonly property alias progressItem: progressTrack

    // Over artwork the palette is not guaranteed to contrast, so text and
    // controls switch to fixed light colours on the dark scrim.
    readonly property bool overArtwork:
        backgroundArtwork.status === Image.Ready

    readonly property color primaryText:
        overArtwork
        ? "#FFFFFF"
        : settings.popupColors.controlCentre.text

    readonly property color secondaryText:
        overArtwork
        ? "#D8D8D8"
        : settings.popupColors.controlCentre.secondaryText

    readonly property color controlColor:
        overArtwork
        ? "#FFFFFF"
        : settings.popupColors.controlCentre.mediaControl

    // One grid for every part (R42): the same inset on all four sides; the
    // artwork, the text and (compact) the controls share one centre line;
    // the progress bar is as far below the content as the inset.
    readonly property real contentInset:
        large ? 14 : settings.controlCentreMediaArtworkInset

    readonly property real progressGap: contentInset

    // Compact: the artwork fills the height left above the progress bar.
    readonly property real artworkSize:
        large
        ? 88
        : Math.max(
            40,
            height - contentInset * 2 - progressGap - settings.controlCentreMediaProgressHeight
        )

    // Vertical centre of the artwork row.
    readonly property real rowCentre: contentInset + artworkSize / 2

    readonly property real progress:
        manager.mediaLength > 0
        ? Math.max(
            0,
            Math.min(
                1,
                manager.mediaPosition / manager.mediaLength
            )
        )
        : 0

    // =================================
    // MAIN CARD
    // =================================

    Rectangle {
        id: cardSurface

        anchors.fill: parent

        radius: root.settings.popupContentRadius(
            root.sharedSurfaceRadius,
            root.settings.controlCentrePadding,
            0,
            width,
            height
        )
        color: root.settings.popupColors.controlCentre.card

        antialiasing: true
        clip: true

        // =================================
        // BACKGROUND ARTWORK
        // =================================

        Image {
            id: backgroundArtwork

            anchors.fill: parent

            visible: false

            source: root.manager.mediaTrackArtUrl

            sourceSize: Qt.size(width, height)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true

            onStatusChanged: {
                if (status === Image.Error)
                    console.warn(
                        "[Media Card] Background artwork failed:",
                        source
                    )
            }
        }

        Item {
            id: backgroundMask

            anchors.fill: parent

            visible: false
            layer.enabled: true
            layer.smooth: true

            Rectangle {
                anchors.fill: parent

                radius: cardSurface.radius

                antialiasing: true
            }
        }

        MultiEffect {
            anchors.fill: parent

            visible: root.overArtwork

            source: backgroundArtwork

            autoPaddingEnabled: false

            blurEnabled: true
            blur: root.settings.controlCentreMediaBlurAmount
            blurMax: root.settings.controlCentreMediaBlurMax

            // Darken so text and controls stay readable.
            brightness: -root.settings.controlCentreMediaDarken

            maskEnabled: true
            // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            maskSource: backgroundMask
        }

        // Extra scrim: guarantees contrast on very bright artwork.
        Rectangle {
            anchors.fill: parent

            visible: root.overArtwork

            radius: cardSurface.radius

            color: "#000000"
            opacity: root.settings.controlCentreMediaScrimOpacity

            antialiasing: true
        }

        // =================================
        // ALBUM ARTWORK
        // =================================

        Rectangle {
            id: artworkFrame

            x: root.contentInset
            y: root.contentInset

            width: root.artworkSize
            height: root.artworkSize

            radius: root.settings.concentricRadius(
                cardSurface.radius,
                root.contentInset,
                width,
                height
            )

            color: root.settings.popupColors.controlCentre.elevated

            antialiasing: true
            clip: true

            Image {
                id: albumArtwork

                anchors.fill: parent

                source: root.manager.mediaTrackArtUrl

                fillMode: Image.PreserveAspectCrop
                asynchronous: true

                visible: false

                sourceSize: Qt.size(
                    root.artworkSize * 2,
                    root.artworkSize * 2
                )

                onStatusChanged: {
                    if (status === Image.Error)
                        console.warn(
                            "[Media Card] Album artwork failed:",
                            source
                        )
                }
            }

            Item {
                id: albumMask

                anchors.fill: parent

                visible: false
                layer.enabled: true
                layer.smooth: true

                Rectangle {
                    anchors.fill: parent

                    radius: artworkFrame.radius

                    antialiasing: true
                }
            }

            MultiEffect {
                anchors.fill: parent

                visible: albumArtwork.status === Image.Ready

                source: albumArtwork

                autoPaddingEnabled: false

                maskEnabled: true
                // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                maskSource: albumMask
            }

            // Artwork fallback.

            AdaptiveIcon {
                anchors.centerIn: parent

                settings: root.settings

                width: root.settings.controlCentreMediaPrimaryIconSize
                height: width

                source:
                    root.settings.controlCentreAssetIconSource("music")

                tintColor: root.controlColor

                fillMode: Image.PreserveAspectFit

                visible: albumArtwork.status !== Image.Ready
            }

        }

        // =================================
        // TRACK INFORMATION
        // =================================

        Column {
            id: information

            x: artworkFrame.x
                + artworkFrame.width
                + root.settings.controlCentreMediaContentGap

            // Centred on the artwork.
            y: Math.round(root.rowCentre - height / 2)

            width: Math.max(
                0,
                (root.large ? cardSurface.width - root.contentInset : playbackControls.x)
                    - x
                    - (root.large ? 0 : root.settings.controlCentreMediaContentGap)
            )

            spacing: root.settings.controlCentreMediaInfoSpacing

            Text {
                textFormat: Text.PlainText
                width: parent.width

                text:
                    root.manager.mediaTrackTitle
                    || "Nothing playing"

                color: root.primaryText

                font.family: root.settings.fontFamily

                font.pixelSize:
                    root.settings.controlCentreMediaTitleFontSize + (root.large ? 2 : 0)

                font.weight: root.settings.mediumFontWeight
                font.letterSpacing: root.settings.letterSpacing

                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width

                text:
                    root.manager.mediaTrackArtist
                    || "Play music to get started"

                color: root.secondaryText

                font.family: root.settings.fontFamily

                font.pixelSize:
                    root.settings.controlCentreMediaArtistFontSize

                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width

                text: root.manager.mediaTrackAlbum

                color: root.secondaryText

                font.family: root.settings.fontFamily

                font.pixelSize:
                    root.settings.controlCentreMediaAlbumFontSize

                elide: Text.ElideRight
                maximumLineCount: 1

                visible: text !== ""
            }
        }

        // =================================
        // PLAYBACK CONTROLS
        // =================================

        Row {
            id: playbackControls

            width: root.settings.controlCentreMediaControlsWidth

            height: root.settings.controlCentreMediaControlButtonSize

            x:
                root.large
                ? Math.round((parent.width - width) / 2)
                : parent.width - width - root.contentInset

            y:
                root.large
                ? progressTrack.y - root.progressGap - height
                : Math.round(root.rowCentre - height / 2)

            spacing:
                root.settings.controlCentreMediaControlSpacing

            // ---------------------------------
            // PREVIOUS
            // ---------------------------------

            Item {
                width: root.settings.controlCentreMediaControlButtonSize
                height: root.settings.controlCentreMediaControlButtonSize

                opacity:
                    root.manager.mediaCanGoPrevious
                    ? 1.0
                    : root.settings.controlCentreMediaDisabledOpacity

                
                    AdaptiveIcon {
                        id: previousIcon

                        anchors.centerIn: parent

                        settings: root.settings

                        width: root.settings.controlCentreMediaIconSize
                        height: width

                        source:
                            root.settings.controlCentreAssetIconSource("previous")

                        // The same colour as the other media buttons (R53).
                        tintColor: root.controlColor

                        fillMode: Image.PreserveAspectFit
                    }


                TapHandler {
                    enabled: root.manager.mediaCanGoPrevious

                    onTapped: root.manager.previousTrack()
                }
            }

            // ---------------------------------
            // PLAY / PAUSE
            // ---------------------------------

            Item {
                width: root.settings.controlCentreMediaControlButtonSize
                height: root.settings.controlCentreMediaControlButtonSize

                opacity:
                    root.manager.mediaCanTogglePlaying
                    ? 1.0
                    : root.settings.controlCentreMediaDisabledOpacity

                
                AdaptiveIcon {
                    id: playbackIcon

                    anchors.centerIn: parent

                    settings: root.settings

                    width: root.settings.controlCentreMediaPrimaryIconSize
                    height: width

                    source:
                        root.settings.controlCentreAssetIconSource(
                            root.manager.mediaIsPlaying
                            ? "pause"
                            : "play"
                        )

                    tintColor: root.controlColor

                    fillMode: Image.PreserveAspectFit
                }


                TapHandler {
                    enabled: root.manager.mediaCanTogglePlaying

                    onTapped: root.manager.toggleMediaPlayback()
                }
            }

            // ---------------------------------
            // NEXT
            // ---------------------------------

            Item {
                width: root.settings.controlCentreMediaControlButtonSize
                height: root.settings.controlCentreMediaControlButtonSize

                opacity:
                    root.manager.mediaCanGoNext
                    ? 1.0
                    : root.settings.controlCentreMediaDisabledOpacity

                
                AdaptiveIcon {
                    id: nextIcon

                    anchors.centerIn: parent

                    settings: root.settings

                    width: root.settings.controlCentreMediaIconSize
                    height: width

                    source:
                        root.settings.controlCentreAssetIconSource("next")

                    tintColor: root.controlColor

                    fillMode: Image.PreserveAspectFit
                }


                TapHandler {
                    enabled: root.manager.mediaCanGoNext

                    onTapped: root.manager.nextTrack()
                }
            }
        }

        // =================================
        // PLAYBACK PROGRESS
        // =================================

        Rectangle {
            id: progressTrack

            x: root.contentInset

            y: parent.height
                - root.contentInset
                - height

            width: parent.width - root.contentInset * 2

            height: root.settings.controlCentreMediaProgressHeight

            radius: root.settings.capsuleRadius(width, height)

            color:
                root.overArtwork
                ? "#40FFFFFF"
                : root.settings.popupColors.controlCentre.mediaProgressTrack

            antialiasing: true
            clip: true

            Rectangle {
                width: progressTrack.width * root.progress
                height: parent.height

                radius: parent.radius

                color:
                    root.overArtwork
                    ? "#FFFFFF"
                    : root.settings.popupColors.controlCentre.mediaProgress

                antialiasing: true
            }
        }
    }
}
