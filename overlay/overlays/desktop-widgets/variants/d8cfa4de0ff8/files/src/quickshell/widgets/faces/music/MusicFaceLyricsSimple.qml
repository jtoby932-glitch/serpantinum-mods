import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import "../../../reusables"
import "../../../"
import "../christmas"
import "../../../bar/faces/christmas"

Item {
    id: root
    anchors.fill: parent
    clip: true

    property bool previewMode: false

    readonly property bool christmasRunning: Festive.decorations && root.visible
    readonly property real decorU: Math.max(0.5, Math.min(root.width, root.height) / 140)

    property real minWidth: 180
    property real minHeight: 60
    property real maxWidth: 2400
    property real maxHeight: 1200
    property real minAspect: 0.5
    property real maxAspect: 8.0
    property bool isRound: false

    SubscriptionGate {
        target: Lyrics
        wanted: root.visible && !root.previewMode
    }

    property int lyricsLines: 1
    property string lyricsAlignment: "left"
    property bool hideText: false
    property real lyricsFontSize: 100

    function getThemePrimaryColor() {
        if (typeof ThemeBackend !== "undefined") {
            if (ThemeBackend.primary) return Qt.color(ThemeBackend.primary);
            if (ThemeBackend.blue) return Qt.color(ThemeBackend.blue);
            if (ThemeBackend.mauve) return Qt.color(ThemeBackend.mauve);
        }
        if (typeof MprisController !== "undefined" && MprisController.primaryColor) {
            return Qt.color(MprisController.primaryColor);
        }
        return Qt.color("#89b4fa");
    }

    readonly property color primaryColor: getThemePrimaryColor()
    ArtColour { id: artTint; z: -1 }
    LyricsColourPref { id: lyricsPref }
    // serp: the album's colour (accent as fallback), or the wallpaper's accent (look.lyrics_colour)
    readonly property color activeLineColor: lyricsPref.wallpaper ? ThemeBackend.mauve : artTint.color

    readonly property real sideMargin: Math.max(Scaler.s(12), root.width * 0.05)
    readonly property real refWidth: Scaler.s(320)
    readonly property real refHeight: Scaler.s(100)
    readonly property real effectiveSize: Math.sqrt((root.width / Math.max(1, refWidth)) * (root.height / Math.max(1, refHeight)))
    readonly property real fontScale: Math.pow(Math.max(0.3, effectiveSize), 0.38)

    readonly property real baseActiveFont: Math.max(Scaler.s(11), Math.min(root.height * 0.24, Scaler.s(15) * fontScale)) * Math.max(50, Math.min(200, root.lyricsFontSize)) / 100

    LyricsView {
        id: lyricsViewport
        anchors.fill: parent
        alignment: root.lyricsAlignment
        visible: opacity > 0.0
        opacity: (Lyrics.isMediaActive && Lyrics.hasLyrics) ? 1.0 : 0.0
        linesBehind: Math.max(0, Math.min(4, Math.round(root.lyricsLines)))
        linesAfter: Math.max(0, Math.min(4, Math.round(root.lyricsLines)))
        sideMargin: root.sideMargin
        baseActiveFont: root.baseActiveFont
        lineHeight: Math.max(Scaler.s(18), root.baseActiveFont * 1.4)
        lineSpacing: Math.max(Scaler.s(2), root.baseActiveFont * 0.25)
        activeLineColor: root.activeLineColor
        inactiveLineColor: "#ffffff"
        inactiveOpacity: 0.70
        fontFamily: (typeof ThemeBackend !== "undefined" && ThemeBackend.fontFamily) ? ThemeBackend.fontFamily : "sans-serif"

        layer.enabled: root.visible && visible && width > 0 && height > 0
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowVerticalOffset: Scaler.s(1.5)
            shadowHorizontalOffset: 0
            shadowBlur: 0.35
            shadowOpacity: 0.55
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutQuad
            }
        }
    }

    // serp: designed empty states instead of a stray line of text on the desktop.
    //   nothing playing -> nothing at all; searching -> three accent dots breathing in turn;
    //   no lyrics -> a small letterspaced note that bows out after a few seconds.
    Item {
        id: emptyState
        anchors.fill: parent
        readonly property string mode: !Lyrics.isMediaActive ? "idle"
            : (Lyrics.hasLyrics ? "lyrics" : (Lyrics.loading ? "search" : "none"))
        property bool noteShown: false
        onModeChanged: {
            if (mode === "none") { noteShown = true; noteTimer.restart(); }
            else noteShown = false;
        }
        Component.onCompleted: if (mode === "none") { noteShown = true; noteTimer.restart(); }
        Timer { id: noteTimer; interval: 5000; onTriggered: emptyState.noteShown = false }

        visible: !root.hideText && opacity > 0.01
        opacity: (mode === "search" || (mode === "none" && noteShown)) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 520; easing.type: Easing.OutCubic } }

        function place(w) {
            return root.lyricsAlignment === "left" ? root.sideMargin
                 : root.lyricsAlignment === "right" ? width - w - root.sideMargin
                 : (width - w) / 2;
        }

        Row {
            id: dots
            spacing: Scaler.s(8)
            x: emptyState.place(width)
            anchors.verticalCenter: parent.verticalCenter
            visible: emptyState.mode === "search"
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    width: Scaler.s(6); height: width; radius: width / 2
                    color: root.primaryColor
                    opacity: 0.22
                    scale: 0.8
                    SequentialAnimation {
                        running: dots.visible && emptyState.visible
                        loops: Animation.Infinite
                        PauseAnimation { duration: index * 150 }
                        ParallelAnimation {
                            NumberAnimation { target: parent; property: "opacity"; to: 1; duration: 300; easing.type: Easing.OutQuad }
                            NumberAnimation { target: parent; property: "scale"; to: 1.15; duration: 300; easing.type: Easing.OutBack }
                        }
                        ParallelAnimation {
                            NumberAnimation { target: parent; property: "opacity"; to: 0.22; duration: 560; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: parent; property: "scale"; to: 0.8; duration: 560; easing.type: Easing.InOutQuad }
                        }
                        PauseAnimation { duration: (2 - index) * 150 + 200 }
                    }
                }
            }
        }

        Column {
            id: note
            visible: emptyState.mode === "none"
            x: emptyState.place(width)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Scaler.s(3)
            // drifts up a touch as it appears, back down as it leaves
            transform: Translate { y: emptyState.opacity < 1 ? (1 - emptyState.opacity) * Scaler.s(6) : 0 }
            Text {
                anchors.horizontalCenter: root.lyricsAlignment === "center" ? parent.horizontalCenter : undefined
                text: "\u266A"
                color: root.primaryColor
                font.pixelSize: Scaler.s(16)
                opacity: 0.9
            }
            Text {
                anchors.horizontalCenter: root.lyricsAlignment === "center" ? parent.horizontalCenter : undefined
                text: (typeof I18n !== "undefined" ? I18n.t("music.no_lyrics") : "No lyrics found").toLowerCase()
                font.family: (typeof ThemeBackend !== "undefined" && ThemeBackend.fontFamily) ? ThemeBackend.fontFamily : "sans-serif"
                font.pixelSize: Scaler.s(10)
                font.weight: Font.Medium
                font.letterSpacing: Scaler.s(2.2)
                color: "#ffffff"
                opacity: 0.62
            }
        }

        layer.enabled: root.visible && visible && width > 0 && height > 0
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowVerticalOffset: Scaler.s(1.5)
            shadowHorizontalOffset: 0
            shadowBlur: 0.35
            shadowOpacity: 0.55
        }
    }

    Loader {
        active: Festive.decorations
        anchors.fill: parent
        z: 5
        sourceComponent: Item {
            anchors.fill: parent
            enabled: false

            readonly property bool textRight: root.lyricsAlignment === "right" || (root.lyricsAlignment === "left" && I18n.rtl)
            readonly property bool textCenter: root.lyricsAlignment === "center"
            readonly property bool hollyOnLeft: textCenter ? I18n.rtl : textRight

            WidgetSnowDrift {
                anchors.fill: parent
                u: root.decorU
                running: root.christmasRunning
                count: 2
                maxOpacity: 0.24
                minFaceSize: 90
                seed: 541
            }

            WidgetTwinkleStars {
                anchors.fill: parent
                u: root.decorU
                running: root.christmasRunning
                maxOpacity: 0.55
                seed: 441
                customPoints: textCenter
                    ? [
                        { fx: 0.07, fy: 0.16, size: 5.8, gold: true, period: 1400 },
                        { fx: 0.93, fy: 0.18, size: 5.2, gold: false, period: 1700 },
                        { fx: 0.12, fy: 0.84, size: 4.8, gold: false, period: 1900 },
                        { fx: 0.88, fy: 0.82, size: 5.6, gold: true, period: 1500 }
                      ]
                    : (textRight
                        ? [
                            { fx: 0.08, fy: 0.16, size: 5.8, gold: true, period: 1400 },
                            { fx: 0.22, fy: 0.84, size: 5.0, gold: false, period: 1800 },
                            { fx: 0.92, fy: 0.16, size: 5.2, gold: true, period: 1600 }
                          ]
                        : [
                            { fx: 0.92, fy: 0.16, size: 5.8, gold: true, period: 1400 },
                            { fx: 0.78, fy: 0.84, size: 5.0, gold: false, period: 1800 },
                            { fx: 0.08, fy: 0.16, size: 5.2, gold: true, period: 1600 }
                          ])
            }

            FestiveHolly {
                visible: root.height >= 72
                u: root.decorU * 0.62
                mirrored: hollyOnLeft
                leafColor: Festive.green
                berryColor: Festive.red
                x: hollyOnLeft ? Math.max(2, 4 * root.decorU) : Math.max(0, parent.width - width - 4 * root.decorU)
                y: Math.max(2, 4 * root.decorU)
                rotation: hollyOnLeft ? -10 : 10
            }
        }
    }
}
