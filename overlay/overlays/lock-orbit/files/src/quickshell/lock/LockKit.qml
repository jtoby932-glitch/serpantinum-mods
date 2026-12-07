import QtQuick
import Quickshell
import Quickshell.Io
import "../"

// lock-styles: the shared base of the animated lock screens (Vault, Shatter, Tide, Expressive, Signal, Nebula).
// Everything that has to be right for a lock lives here once, taken from OrbitLock.qml: the LockScreen
// contract (Lock.qml keeps PAM, fingerprint, attempt limits and the power processes), focus rules, typing,
// Caps Lock, the idle reset, the intro/outro and the unlock safety net. A style is `LockKit { ... }` and only draws.
//
// For the style to animate from:
//   intro 0->1 on lock, outro 0->1 while unlocking (then completeUnlock), shake (-1..1) on a wrong password
//   typed (the text; draw typed.length, never the characters), active, authenticating, lockedOut, failed
//   signals keyAdded(), keyRemoved(), cleared(), wrong()
//   statusText / statusBad, power(act) for buttons, dur(ms) honours look.lock_anim
FocusScope {
    id: kit
    required property var surface
    required property var root
    required property var rootLock
    required property var pam
    required property var lockUI
    required property var suspendProcess
    required property var reloadProcess
    required property var poweroffProcess
    property bool previewMode: false
    signal previewClose()

    // a style may need longer to leave (shards falling, doors opening)
    property int outroMs: 650
    property int introMs: 900

    signal keyAdded()
    signal keyRemoved()
    signal cleared()
    signal wrong()

    anchors.fill: parent
    focus: true

    function s(v) { return Scaler.s(v); }

    // ---- options (look.lock_* in ~/.config/serp-settings/hypr.ini) ----------------------------------------
    property string blurLevel: "strong"
    property bool showSeconds: true
    property bool showMedia: true
    property bool showWeather: true
    property bool showGreeting: true
    property bool showAvatar: true
    property string anim: "full"            // full | subtle | off
    readonly property bool still: kit.anim === "off"
    readonly property bool calm: kit.anim !== "full"
    function dur(ms) { return kit.anim === "off" ? 0 : kit.anim === "subtle" ? Math.round(ms * 0.6) : ms; }
    function _opt(t, key, def) {
        let m = String(t || "").match(new RegExp("^look\\.lock_" + key + "=(.*)$", "m"));
        return m ? m[1].trim() : def;
    }
    function readOptions() {
        let t = ini.text();
        kit.blurLevel = kit._opt(t, "blur", "strong");
        kit.showSeconds = kit._opt(t, "seconds", "true") !== "false";
        kit.showMedia = kit._opt(t, "media", "true") !== "false";
        kit.showWeather = kit._opt(t, "weather", "true") !== "false";
        kit.showGreeting = kit._opt(t, "greeting", "true") !== "false";
        kit.showAvatar = kit._opt(t, "avatar", "true") !== "false";
        kit.anim = kit._opt(t, "anim", "full");
    }
    FileView {
        id: ini
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onTextChanged: kit.readOptions()
    }

    // ---- state ----------------------------------------------------------------------------------------------
    property string typed: ""
    readonly property int count: kit.typed.length
    readonly property bool authenticating: kit.lockUI.authenticating
    readonly property bool active: kit.typed.length > 0 || kit.lockUI.authenticating
    readonly property bool unlocking: kit.root.isUnlocking
    readonly property bool lockedOut: kit.lockUI.lockedOut
    readonly property bool failed: kit.lockUI.failed
    property bool capsLock: false
    property real intro: 0
    property real outro: 0
    property real shake: 0
    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: kit.now = new Date() }
    readonly property string hh: Qt.formatDateTime(kit.now, "HH")
    readonly property string mm: Qt.formatDateTime(kit.now, "mm")
    readonly property string ss: Qt.formatDateTime(kit.now, "ss")
    readonly property string dateText: Qt.formatDateTime(kit.now, "dddd d MMMM")
    readonly property string greeting: {
        let h = kit.now.getHours();
        let name = SystemInfo.username ? String(SystemInfo.username) : "";
        name = name.charAt(0).toUpperCase() + name.slice(1);
        let g = h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
        return name !== "" ? g + ", " + name : g;
    }
    readonly property string avatarSource: kit.showAvatar && SystemInfo.avatarPath && SystemInfo.avatarPath !== ""
        ? (String(SystemInfo.avatarPath).startsWith("file://") ? SystemInfo.avatarPath : "file://" + SystemInfo.avatarPath) : ""

    readonly property bool statusBad: kit.lockUI.failed || kit.lockedOut
    readonly property string statusText: {
        if (kit.unlocking) return "Welcome back";
        if (kit.lockedOut) return kit.lockUI.statusText || "Too many attempts. Wait a moment";
        if (kit.lockUI.authenticating) return "Checking…";
        if (kit.lockUI.failed && !kit.active) return "That password didn't work. Try again";
        if (kit.capsLock && kit.active) return "Caps Lock is on";
        if (kit.root.fingerprintAvailable && kit.lockUI.fpState === "ready" && !kit.active) return "Type your password or touch the sensor";
        return kit.active ? "Press Enter to unlock" : "Type your password to unlock";
    }

    readonly property string screenName: (kit.surface && kit.surface.screen && kit.surface.screen.name) ? kit.surface.screen.name : ""
    readonly property var lockSettings: Config.getSetting("lockscreen", {})
    readonly property string wallpaperSource: {
        let custom = kit.lockSettings && kit.lockSettings.backgroundMode === "custom" && kit.lockSettings.customBackground ? String(kit.lockSettings.customBackground) : "";
        if (custom !== "" && !/\.(mp4|mkv|mov|webm)$/i.test(custom)) return "file://" + custom;
        let dir = Caching.getCacheDir("wallpaper");
        return "file://" + dir + (kit.screenName !== "" ? "/current_wallpaper_" + kit.screenName + ".png" : "/current_wallpaper.png");
    }
    function wallpaperFallback() {
        let p = Wallpaper.getWallpaperPath(kit.screenName);
        return (p && !/\.(mp4|mkv|mov|webm)$/i.test(p)) ? "file://" + p : "";
    }
    readonly property string freezePath: {
        if (!kit.root.freezeTimestamp || kit.root.freezeTimestamp === "") return "";
        let n = kit.screenName !== "" ? kit.screenName : "default";
        return "file://" + Caching.getRunDir("screenshot") + "/lock_freeze_" + n + "_" + kit.root.freezeTimestamp + ".png";
    }

    // what is under the lock: the frozen desktop if Lock.qml took one, else the sharp wallpaper
    readonly property string desktopSource: kit.freezePath !== "" ? kit.freezePath : kit.wallpaperSource
    // a style shows the frozen desktop first and calls this once it has loaded, to start the intro
    function frozenReady() { if (!introAnim.running && kit.intro < 1 && !kit.still) { introKick.stop(); introAnim.start(); } }

    // ---- focus ------------------------------------------------------------------------------------------------
    function restoreFocus() {
        if (!kit.rootLock.locked || kit.unlocking) return;
        if (!kit.activeFocus) { kit.focus = true; kit.forceActiveFocus(); }
    }
    onActiveFocusChanged: if (!activeFocus && kit.rootLock.locked && !kit.unlocking) Qt.callLater(kit.restoreFocus)
    Connections {
        target: kit.rootLock
        function onLockedChanged() { if (kit.rootLock.locked) kit.restoreFocus(); }
    }
    Connections {
        target: kit.surface
        ignoreUnknownSignals: true
        function onVisibleChanged() { if (kit.surface.visible) kit.restoreFocus(); }
    }
    Connections {
        target: kit.root
        function onResumeRevisionChanged() { kit.restoreFocus(); kit.clear(); }
    }

    // ---- typing -------------------------------------------------------------------------------------------------
    function clear() { if (kit.typed !== "") { kit.typed = ""; kit.cleared(); } }
    function submit() {
        if (kit.typed.length === 0 || kit.lockUI.authenticating || kit.lockedOut || kit.unlocking) return;
        kit.lockUI.inputActive = true;
        kit.lockUI.submitPassword(kit.typed);
    }
    Keys.onPressed: (event) => {
        event.accepted = true;
        if (event.isAutoRepeat && event.key !== Qt.Key_Backspace) return;
        if (kit.unlocking) return;
        capsProbe.restart();
        if (event.key === Qt.Key_Escape) {
            if (kit.previewMode && kit.typed === "") { kit.previewClose(); return; }
            kit.clear(); kit.lockUI.inputActive = false; return;
        }
        if (kit.lockedOut || kit.lockUI.authenticating) return;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { kit.submit(); return; }
        if (event.key === Qt.Key_Backspace) {
            if (event.modifiers & Qt.ControlModifier) kit.clear();
            else if (kit.typed.length > 0) { kit.typed = kit.typed.slice(0, -1); kit.keyRemoved(); }
            return;
        }
        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_U) { kit.clear(); return; }
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) return;
        if (event.text.length > 0 && !(event.modifiers & Qt.ControlModifier) && event.text.charCodeAt(0) >= 32 && kit.typed.length < 256) {
            kit.typed += event.text;
            kit.lockUI.inputActive = true;
            idle.restart();
            kit.keyAdded();
        }
    }
    Timer { id: idle; interval: 15000; onTriggered: if (!kit.lockUI.authenticating) { kit.clear(); kit.lockUI.inputActive = false; } }

    Connections {
        target: kit.lockUI
        function onFailedChanged() {
            if (kit.lockUI.failed) {
                kit.typed = "";
                kit.wrong();
                if (!kit.still) shakeAnim.restart();
            }
        }
    }
    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: kit; property: "shake"; to: 1; duration: 60 }
        NumberAnimation { target: kit; property: "shake"; to: -1; duration: 90 }
        NumberAnimation { target: kit; property: "shake"; to: 0.6; duration: 80 }
        NumberAnimation { target: kit; property: "shake"; to: -0.3; duration: 70 }
        NumberAnimation { target: kit; property: "shake"; to: 0; duration: 60 }
    }

    Timer { id: capsProbe; interval: 120; onTriggered: if (!capsProc.running) capsProc.running = true }
    Process {
        id: capsProc
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let d = JSON.parse(text), on = false;
                    for (let k of (d.keyboards || [])) if (k.capsLock) on = true;
                    kit.capsLock = on;
                } catch (e) {}
            }
        }
    }

    // ---- intro / outro ----------------------------------------------------------------------------------------------
    NumberAnimation { id: introAnim; target: kit; property: "intro"; from: 0; to: 1; duration: kit.dur(kit.introMs); easing.type: Easing.OutCubic }
    Timer { id: introKick; interval: 350; onTriggered: if (!introAnim.running && kit.intro < 1) introAnim.start() }
    Component.onCompleted: {
        kit.readOptions();
        kit.restoreFocus();
        capsProc.running = true;
        if (kit.root.staticLock || kit.still || kit.freezePath === "") { if (kit.still) kit.intro = 1; else introAnim.start(); }
        else introKick.start();
    }
    onUnlockingChanged: {
        if (kit.unlocking) {
            introAnim.stop();
            kit.intro = 1;
            outroAnim.restart();
            unlockSafety.restart();
        }
    }
    SequentialAnimation {
        id: outroAnim
        NumberAnimation { target: kit; property: "outro"; from: 0; to: 1; duration: kit.dur(kit.outroMs); easing.type: Easing.Linear }
        ScriptAction { script: kit.finishUnlock() }
    }
    Timer { id: unlockSafety; interval: kit.outroMs + 900; onTriggered: kit.finishUnlock() }
    property bool _done: false
    function finishUnlock() {
        if (kit._done) return;
        kit._done = true;
        unlockSafety.stop();
        kit.typed = "";
        if (kit.previewMode) { kit.previewClose(); return; }
        kit.root.completeUnlock();
    }
    // easing helpers for styles that drive several things off the linear intro/outro
    function inOut(t) { t = Math.max(0, Math.min(1, t)); return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2; }
    function outC(t) { t = Math.max(0, Math.min(1, t)); return 1 - Math.pow(1 - t, 3); }
    function inC(t) { t = Math.max(0, Math.min(1, t)); return t * t * t; }
    // a stage of a 0..1 timeline: 0 before a, 1 after b
    function seg(t, a, b) { return Math.max(0, Math.min(1, (t - a) / (b - a))); }

    // ---- power -----------------------------------------------------------------------------------------------------
    function power(act) {
        kit.restoreFocus();
        if (kit.previewMode) { toast.show(act === "suspend" ? "Would go to sleep" : act === "reboot" ? "Would restart" : "Would shut down"); return; }
        if (act === "suspend") kit.suspendProcess.running = true;
        else if (act === "reboot") kit.reloadProcess.running = true;
        else if (act === "poweroff") kit.poweroffProcess.running = true;
    }

    // preview only: what a power button would have done (always on top)
    Rectangle {
        id: toast
        z: 1000
        visible: opacity > 0.01
        opacity: 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: kit.s(60)
        height: kit.s(48); width: toastTxt.implicitWidth + kit.s(40); radius: height / 2
        color: ThemeBackend.mauve
        Text { id: toastTxt; anchors.centerIn: parent; font.family: ThemeBackend.fontFamily; font.pixelSize: kit.s(17); font.weight: Font.Bold; color: ThemeBackend.crust }
        function show(t) { toastTxt.text = t; opacity = 1; toastHide.restart(); }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Timer { id: toastHide; interval: 1800; onTriggered: toast.opacity = 0 }
    }
}
