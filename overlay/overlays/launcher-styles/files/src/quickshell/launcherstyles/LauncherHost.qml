import QtQuick
import Quickshell
import Quickshell.Wayland
import "../"

// launcher-styles: the window the new launchers live in. It owns the search engine and the (invisible) text box,
// handles the keys, and runs the open/close progress `shown` (0..1) that each style animates on. A style is a
// plain Item: <Name>Launcher.qml in this folder, given `host` and `eng`.
ShellOverlayWindow {
    id: host

    property var styleWatch: null
    readonly property string style: host.styleWatch ? host.styleWatch.style : "prism"
    readonly property real speed: !host.styleWatch || host.styleWatch.anim === "full" ? 1 : (host.styleWatch.anim === "calm" ? 0.6 : 0)
    readonly property bool still: host.speed === 0

    screen: LauncherController.screen
    WlrLayershell.namespace: "qs-applauncher"
    overlayOpen: LauncherController.isVisible && !(host.styleWatch && host.styleWatch.classic)   // never alongside the classic launcher
    carveBarHole: true
    dismissOnOutsideClick: true
    focusTarget: input
    focusRetryInterval: 60
    maxFocusRetries: 4
    visible: host.overlayOpen || host.shown > 0

    onOutsideClicked: LauncherController.hide()
    onEscapeDismissed: LauncherController.hide()
    function handleEscape() {
        if (eng.actionsOpen) { eng.actionsOpen = false; return true; }
        if (input.text !== "") { input.text = ""; return true; }
        return false;
    }

    // ---- open / close ---------------------------------------------------------------------------------------
    property real shown: 0
    property real launchT: 0           // 0..1 after something was started, for the style's launch flourish
    property int launchedIndex: -1
    function dur(ms) { return host.still ? 0 : Math.round(ms / host.speed); }

    NumberAnimation { id: openAnim; target: host; property: "shown"; to: 1; duration: host.dur(host.styleItem && host.styleItem.introMs !== undefined ? host.styleItem.introMs : 420); easing.type: Easing.Linear }
    NumberAnimation { id: closeAnim; target: host; property: "shown"; to: 0; duration: host.dur(host.styleItem && host.styleItem.outroMs !== undefined ? host.styleItem.outroMs : 260); easing.type: Easing.Linear }
    NumberAnimation { id: launchAnim; target: host; property: "launchT"; from: 0; to: 1; duration: host.dur(380); easing.type: Easing.OutCubic }

    function sync() {
        if (host.overlayOpen) {
            closeAnim.stop();
            host.launchT = 0;
            host.launchedIndex = -1;
            input.text = "";
            host.pointerLive = false;
            host.lastPointer = Qt.point(-1, -1);
            eng.screen = host.screen;
            eng.open = true;
            openAnim.from = host.shown;
            openAnim.restart();
        } else {
            openAnim.stop();
            closeAnim.from = host.shown;
            closeAnim.restart();
            eng.open = false;
        }
    }
    onOverlayOpenChanged: host.sync()
    onMountedReadyChanged: if (host.mountedReady && host.overlayOpen) host.sync()

    LauncherEngine {
        id: eng
        onCloseRequested: LauncherController.hide()
        onLaunched: idx => { host.launchedIndex = idx; launchAnim.restart(); }
    }

    // ---- easing helpers for styles ----------------------------------------------------------------------------
    function seg(t, a, b) { return Math.max(0, Math.min(1, (t - a) / (b - a))); }
    function outC(t) { return 1 - Math.pow(1 - t, 3); }
    function inC(t) { return t * t * t; }
    function outBack(t) { let c = 1.70158; return 1 + (c + 1) * Math.pow(t - 1, 3) + c * Math.pow(t - 1, 2); }
    function hue(c, dh) { return Qt.hsla((c.hslHue + dh + 1) % 1, Math.max(0.35, c.hslSaturation), Math.min(0.75, Math.max(0.55, c.hslLightness)), 1); }

    // ---- the scene ---------------------------------------------------------------------------------------------
    Rectangle {
        id: scrim
        anchors.fill: parent
        z: -5
        color: ThemeBackend.crust
        opacity: (host.styleWatch && !host.styleWatch.dim ? 0 : 0.42) * host.shown
    }

    readonly property var styleFiles: ({ prism: "PrismLauncher.qml", orbit: "OrbitLauncher.qml", carousel: "CarouselLauncher.qml", signal: "SignalLauncher.qml" })
    readonly property var styleItem: styleLoader.item
    onStyleChanged: styleLoader.load()
    Loader {
        id: styleLoader
        anchors.fill: parent
        function load() { styleLoader.setSource(Qt.resolvedUrl(host.styleFiles[host.style] || "PrismLauncher.qml"), { host: host, eng: eng }); }
        Component.onCompleted: styleLoader.load()
        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("launcher-styles: " + source + " failed to load, using the classic launcher");
                // set after this load finishes: changing it now re-evaluates the loader that is creating us (binding loop)
                let w = host.styleWatch;
                if (w) Qt.callLater(() => { w.failed = true; });
            }
        }
    }

    // the pointer only picks things once it has really moved, not when results slide under a still mouse
    property bool pointerLive: false
    property point lastPointer: Qt.point(-1, -1)
    HoverHandler {
        parent: host.contentItem
        onPointChanged: {
            let p = point.scenePosition;
            if (host.lastPointer.x >= 0 && Math.abs(p.x - host.lastPointer.x) + Math.abs(p.y - host.lastPointer.y) > 3) host.pointerLive = true;
            host.lastPointer = p;
        }
    }
    Connections { target: eng; function onQueryChanged() { host.pointerLive = false; } }

    // the text box: invisible, the style draws the query and its own caret
    TextInput {
        id: input
        width: 1; height: 1
        opacity: 0
        focus: true
        onTextChanged: { eng.query = text; cursorPosition = text.length; }
        function forceInputFocus() { forceActiveFocus(); }
        Keys.onPressed: event => {
            let k = event.key;
            // Alt + W A S D work like the arrows (plain W A S D have to type, this is a search box)
            if (host.styleWatch && host.styleWatch.wasd && (event.modifiers & Qt.AltModifier)) {
                if (k === Qt.Key_W) k = Qt.Key_Up;
                else if (k === Qt.Key_A) k = Qt.Key_Left;
                else if (k === Qt.Key_S) k = Qt.Key_Down;
                else if (k === Qt.Key_D) k = Qt.Key_Right;
            }
            let horiz = host.styleItem && host.styleItem.horizontal === true;
            if (k === Qt.Key_Down || (k === Qt.Key_Right && horiz)) { eng.move(1); event.accepted = true; }
            else if (k === Qt.Key_Up || (k === Qt.Key_Left && horiz)) { eng.move(-1); event.accepted = true; }
            else if (k === Qt.Key_Right && !horiz) { eng.move(1); event.accepted = true; }
            else if (k === Qt.Key_Left && !horiz) { eng.move(-1); event.accepted = true; }
            else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) { eng.toggleActions(); event.accepted = true; }
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) { eng.activate(); event.accepted = true; }
        }
    }
}
