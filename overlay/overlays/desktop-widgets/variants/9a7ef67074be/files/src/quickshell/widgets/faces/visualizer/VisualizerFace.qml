import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../../../reusables"
import "../../../"
import "../music"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property bool onLight: false      // serp: set by the widget host over a light wallpaper: bars go near-solid

    readonly property bool christmasRunning: Festive.decorations && root.visible && !root.previewMode

    property real minWidth: 50
    property real minHeight: 50
    property real maxWidth: 99999
    property real maxHeight: 99999
    property real minAspect: 0
    property real maxAspect: 99999

    // serp: a visualiser nobody can see does no work: the spectrum feed pauses while windows hide the desktop
    WindowCover { id: winCover }
    readonly property bool coveredByWindows: winCover.covered


    property bool isVisVisible: visible && !root.previewMode && !root.coveredByWindows

    SubscriptionGate {
        id: spectrumGate
        target: Spectrum
        acquire: "registerConsumer"
        release: "unregisterConsumer"
        wanted: root.isVisVisible
    }

    property real barSpacing: Scaler.s(4)
    property real minBarWidth: Scaler.s(6)
    property int activeBars: Math.max(4, Math.min(128, Math.floor((width + barSpacing) / (minBarWidth + barSpacing))))

    Visualizer {
        id: vis
        anchors.fill: parent
        active: spectrumGate.active
        count: root.activeBars
        spacing: root.barSpacing
        maxLength: height * 0.96
        minLength: Scaler.s(3)
        radiusRatio: 0.35
        opacityBase: root.onLight ? 0.8 : 0.3
        opacityRange: root.onLight ? 0.2 : 0.7
        edgeFade: true
        color: Festive.decorations ? Festive.red : ThemeBackend.mauve
    }

    Loader {
        active: Festive.decorations
        anchors.fill: parent
        z: 5
        sourceComponent: VisualizerChristmasDecor {
            currentLevels: vis.currentLevels
            levelCount: vis.levelCount
            spacing: vis.spacing
            maxLength: vis.maxLength
            minLength: vis.minLength
            radiusRatio: vis.radiusRatio
            edgeFade: vis.edgeFade
            continuous: false
            running: root.christmasRunning
        }
    }
}
