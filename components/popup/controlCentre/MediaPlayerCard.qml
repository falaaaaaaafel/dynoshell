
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

            source: root.manager.mediaTrackArtUrl

            fillMode: Image.PreserveAspectCrop
            asynchronous: true

            opacity:
                status === Image.Ready
                ? root.settings.controlCentreMediaArtworkOpacity
                : 0

            layer.enabled: status === Image.Ready

            layer.effect: MultiEffect {
                blurEnabled: true

                blur: root.settings.controlCentreMediaBlurAmount
                blurMax: root.settings.controlCentreMediaBlurMax

                autoPaddingEnabled: false

                // Rounded mask for the card background.
                maskEnabled: true

                maskSource: Rectangle {
                    width: backgroundArtwork.width
                    height: backgroundArtwork.height

                    radius: cardSurface.radius

                    color: root.settings.popupColors.common.mediaMask

                    antialiasing: true
                }
            }

            onStatusChanged: {
                if (status === Image.Error)
                    console.warn(
                        "[Media Card] Background artwork failed:",
                        source
                    )
            }
        }

        // =================================
        // ADAPTIVE BACKGROUND OVERLAY
        // =================================

        Rectangle {
            anchors.fill: parent

            radius: cardSurface.radius

            color: root.settings.popupColors.controlCentre.card
            opacity: root.settings.controlCentreMediaOverlayOpacity

            antialiasing: true
        }

        // =================================
        // ALBUM ARTWORK
        // =================================

        Rectangle {
            id: artworkFrame

            x: root.settings.controlCentreMediaArtworkInset
            y: root.settings.controlCentreMediaArtworkInset

            width: root.settings.controlCentreMediaArtworkSize
            height: root.settings.controlCentreMediaArtworkSize

            radius: root.settings.concentricRadius(
                cardSurface.radius,
                root.settings.controlCentreMediaArtworkInset,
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

                visible: status === Image.Ready

                // Rounded mask for the album cover.
                layer.enabled: status === Image.Ready

                layer.effect: MultiEffect {
                    autoPaddingEnabled: false
                    maskEnabled: true

                    maskSource: Rectangle {
                        width: albumArtwork.width
                        height: albumArtwork.height

                        radius: artworkFrame.radius

                        color: root.settings.popupColors.common.mediaMask

                        antialiasing: true
                    }
                }

                onStatusChanged: {
                    if (status === Image.Error)
                        console.warn(
                            "[Media Card] Album artwork failed:",
                            source
                        )
                }
            }

            // Artwork fallback.
            
            AdaptiveIcon {
                anchors.centerIn: parent

                settings: root.settings

                width: root.settings.controlCentreMediaPrimaryIconSize
                height: width

                source:
                    root.settings.controlCentreAssetIconSource("music")

                tintColor:
                    root.settings.popupColors.controlCentre.mediaControl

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

            y: root.settings.controlCentreMediaInfoTop

            width: Math.max(
                0,
                playbackControls.x
                    - x
                    - root.settings.controlCentreMediaContentGap
            )

            spacing: root.settings.controlCentreMediaInfoSpacing

            Text {
                width: parent.width

                text:
                    root.manager.mediaTrackTitle
                    || "Nothing playing"

                color: root.settings.popupColors.controlCentre.text

                font.family: root.settings.fontFamily

                font.pixelSize:
                    root.settings.controlCentreMediaTitleFontSize

                font.weight: root.settings.mediumFontWeight
                font.letterSpacing: root.settings.letterSpacing

                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                width: parent.width

                text:
                    root.manager.mediaTrackArtist
                    || "Play music to get started"

                color: root.settings.popupColors.controlCentre.secondaryText

                font.family: root.settings.fontFamily

                font.pixelSize:
                    root.settings.controlCentreMediaArtistFontSize

                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                width: parent.width

                text: root.manager.mediaTrackAlbum

                color: root.settings.popupColors.controlCentre.secondaryText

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

            x: parent.width
                - width
                - root.settings.controlCentreMediaArtworkInset

            y: Math.round(
                (parent.height - height) / 2
            )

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

                        tintColor:
                            root.settings.popupColors.controlCentre.mediaControl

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

                    tintColor:
                        root.settings.popupColors.controlCentre.mediaControl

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

                    tintColor:
                        root.settings.popupColors.controlCentre.mediaControl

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

            x: root.settings.controlCentreMediaArtworkInset

            y: parent.height
                - root.settings.controlCentreMediaProgressBottomInset
                - height

            width: parent.width
                - root.settings.controlCentreMediaArtworkInset * 2

            height: root.settings.controlCentreMediaProgressHeight

            radius: root.settings.capsuleRadius(width, height)

            color: root.settings.popupColors.controlCentre.mediaProgressTrack

            antialiasing: true
            clip: true

            Rectangle {
                width: progressTrack.width * root.progress
                height: parent.height

                radius: parent.radius

                color: root.settings.popupColors.controlCentre.mediaProgress

                antialiasing: true
            }
        }
    }
}
