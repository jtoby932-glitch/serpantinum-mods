import QtQuick
import Quickshell
import Quickshell.Io
import "../"

// lock-orbit / lock-styles: picks the lock screen look. look.lock_style in ~/.config/serp-settings/hypr.ini:
//   orbit (default), vault, shatter, tide, expressive, signal, nebula -> <Name>Lock.qml, loaded by URL so a
//                      problem in one can never break the lock: if it fails to load, the classic screen is used
//   classic         -> the original LockScreen.qml
// The file is watched, so `serp-settings set look.lock_style classic` (e.g. from a TTY) switches a lock that
// is already showing.
FocusScope {
    id: content
    required property var surface
    required property var root
    required property var rootLock
    required property var pam
    required property var lockUI
    required property var suspendProcess
    required property var reloadProcess
    required property var poweroffProcess
    property bool previewMode: false
    property string forceStyle: ""          // preview: show this style whatever the setting says
    signal previewClose()

    anchors.fill: parent
    focus: true

    readonly property var styleFiles: ({ orbit: "OrbitLock.qml", vault: "VaultLock.qml", shatter: "ShatterLock.qml",
        tide: "TideLock.qml", expressive: "ExpressiveLock.qml", signal: "SignalLock.qml", nebula: "NebulaLock.qml" })
    property string style: "orbit"
    property bool orbitFailed: false        // the chosen style failed to load: classic from now on
    readonly property string wanted: content.forceStyle !== "" ? content.forceStyle : content.style
    readonly property string activeStyle: content.orbitFailed || !content.styleFiles[content.wanted] ? "classic" : content.wanted
    readonly property url orbitUrl: Qt.resolvedUrl(content.styleFiles[content.activeStyle] || "OrbitLock.qml")
    readonly property var item: loader.item
    onWantedChanged: content.orbitFailed = false

    function readStyle() {
        let m = String(ini.text() || "").match(/^look\.lock_style=(.*)$/m);
        let v = m ? m[1].trim() : "orbit";
        content.style = (v === "classic" || content.styleFiles[v]) ? v : "orbit";
    }
    FileView {
        id: ini
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onTextChanged: content.readStyle()
    }

    function load() {
        if (content.activeStyle !== "classic") {
            if (String(loader.source) === String(content.orbitUrl) && loader.status !== Loader.Error) return;
            loader.sourceComponent = undefined;
            loader.setSource(content.orbitUrl, {
                surface: content.surface,
                root: content.root,
                rootLock: content.rootLock,
                pam: content.pam,
                lockUI: content.lockUI,
                suspendProcess: content.suspendProcess,
                reloadProcess: content.reloadProcess,
                poweroffProcess: content.poweroffProcess,
                previewMode: content.previewMode
            });
        } else {
            if (loader.sourceComponent === classicComp) return;
            loader.source = "";
            loader.sourceComponent = classicComp;
        }
    }
    onActiveStyleChanged: Qt.callLater(content.load)
    Component.onCompleted: { content.readStyle(); content.load(); }

    Loader {
        id: loader
        anchors.fill: parent
        focus: true
        onStatusChanged: {
            if (status === Loader.Error && String(source) !== "") {
                console.warn("lock-styles: " + source + " failed to load, using the classic lock screen");
                content.orbitFailed = true;
                content.load();
            }
        }
        onLoaded: if (item) item.forceActiveFocus()
    }

    Connections {
        target: loader.item
        ignoreUnknownSignals: true
        function onPreviewClose() { content.previewClose(); }
    }

    Component {
        id: classicComp
        LockScreen {
            surface: content.surface
            root: content.root
            rootLock: content.rootLock
            pam: content.pam
            lockUI: content.lockUI
            suspendProcess: content.suspendProcess
            reloadProcess: content.reloadProcess
            poweroffProcess: content.poweroffProcess
        }
    }
}
