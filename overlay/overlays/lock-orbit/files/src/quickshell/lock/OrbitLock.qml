import QtQuick
import QtQuick.Effects
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../"

// lock-orbit: the "Orbit" lock screen. Same contract as LockScreen.qml (Lock.qml keeps all of the
// authentication: PAM, fingerprint, attempt limits, suspend/restart/shut down). This file is only the look:
//   - a big clock and greeting on the left
//   - on the right your picture inside a ring; each character you type lands on the ring as a bead,
//     a small dot orbits once a minute as the seconds hand
//   - music, weather and power buttons along the bottom
// Options are look.lock_* in ~/.config/serp-settings/hypr.ini (Settings > Personal > Lock screen look).
// Unlock contract: when root.isUnlocking turns true, play the exit and then call root.completeUnlock()
// (a safety timer calls it anyway).
FocusScope {
    id: ls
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

    anchors.fill: parent
    focus: true

    function s(v) { return Scaler.s(v); }

    // ---- options ---------------------------------------------------------------------------------
    property string clockStyle: "stacked"   // stacked | inline
    property string blurLevel: "strong"     // off | light | strong
    property bool showSeconds: true
    property bool showMedia: true
    property bool showWeather: true
    property bool showGreeting: true
    property bool showAvatar: true
    property string anim: "full"            // full | subtle | off
    function dur(ms) { return ls.anim === "off" ? 0 : ls.anim === "subtle" ? Math.round(ms * 0.6) : ms; }
    function _opt(t, key, def) {
        let m = String(t || "").match(new RegExp("^look\\.lock_" + key + "=(.*)$", "m"));
        return m ? m[1].trim() : def;
    }
    function readOptions() {
        let t = ini.text();
        ls.clockStyle = ls._opt(t, "clock", "stacked");
        ls.blurLevel = ls._opt(t, "blur", "strong");
        ls.showSeconds = ls._opt(t, "seconds", "true") !== "false";
        ls.showMedia = ls._opt(t, "media", "true") !== "false";
        ls.showWeather = ls._opt(t, "weather", "true") !== "false";
        ls.showGreeting = ls._opt(t, "greeting", "true") !== "false";
        ls.showAvatar = ls._opt(t, "avatar", "true") !== "false";
        ls.anim = ls._opt(t, "anim", "full");
    }
    FileView {
        id: ini
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onTextChanged: ls.readOptions()
    }

    // ---- state -------------------------------------------------------------------------------------
    property string typed: ""
    readonly property bool active: ls.typed.length > 0 || ls.lockUI.authenticating
    readonly property bool unlocking: ls.root.isUnlocking
    readonly property bool lockedOut: ls.lockUI.lockedOut
    property bool capsLock: false
    property real intro: 0        // 0 -> 1 when the lock appears
    property real outro: 0        // 0 -> 1 while unlocking
    property real shake: 0

    readonly property string screenName: (ls.surface && ls.surface.screen && ls.surface.screen.name) ? ls.surface.screen.name : ""
    readonly property var lockSettings: Config.getSetting("lockscreen", {})
    readonly property string wallpaperSource: {
        let custom = ls.lockSettings && ls.lockSettings.backgroundMode === "custom" && ls.lockSettings.customBackground ? String(ls.lockSettings.customBackground) : "";
        if (custom !== "" && !/\.(mp4|mkv|mov|webm)$/i.test(custom)) return "file://" + custom;
        let dir = Caching.getCacheDir("wallpaper");
        return "file://" + dir + (ls.screenName !== "" ? "/current_wallpaper_" + ls.screenName + ".png" : "/current_wallpaper.png");
    }
    readonly property string freezePath: {
        if (!ls.root.freezeTimestamp || ls.root.freezeTimestamp === "") return "";
        let n = ls.screenName !== "" ? ls.screenName : "default";
        return "file://" + Caching.getRunDir("screenshot") + "/lock_freeze_" + n + "_" + ls.root.freezeTimestamp + ".png";
    }

    // ---- focus (same rules as the classic screen) --------------------------------------------------------
    function restoreFocus() {
        if (!ls.rootLock.locked || ls.unlocking) return;
        if (!ls.activeFocus) { ls.focus = true; ls.forceActiveFocus(); }
    }
    onActiveFocusChanged: if (!activeFocus && ls.rootLock.locked && !ls.unlocking) Qt.callLater(ls.restoreFocus)
    Connections {
        target: ls.rootLock
        function onLockedChanged() { if (ls.rootLock.locked) ls.restoreFocus(); }
    }
    Connections {
        target: ls.surface
        ignoreUnknownSignals: true
        function onVisibleChanged() { if (ls.surface.visible) ls.restoreFocus(); }
    }
    Connections {
        target: ls.root
        function onResumeRevisionChanged() { ls.restoreFocus(); ls.typed = ""; }
    }

    // ---- typing ------------------------------------------------------------------------------------------
    function submit() {
        if (ls.typed.length === 0 || ls.lockUI.authenticating || ls.lockedOut || ls.unlocking) return;
        ls.lockUI.inputActive = true;
        ls.lockUI.submitPassword(ls.typed);
    }
    Keys.onPressed: (event) => {
        event.accepted = true;
        // a stalled compositor can hold back key releases (resume from suspend); only Backspace may repeat
        if (event.isAutoRepeat && event.key !== Qt.Key_Backspace) return;
        if (ls.unlocking) return;
        capsProbe.restart();
        if (event.key === Qt.Key_Escape) {
            if (ls.previewMode && ls.typed === "") { ls.previewClose(); return; }
            ls.typed = ""; ls.lockUI.inputActive = false; return;
        }
        if (ls.lockedOut || ls.lockUI.authenticating) return;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { ls.submit(); return; }
        if (event.key === Qt.Key_Backspace) {
            if (event.modifiers & Qt.ControlModifier) ls.typed = "";
            else ls.typed = ls.typed.slice(0, -1);
            return;
        }
        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_U) { ls.typed = ""; return; }
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) return;
        if (event.text.length > 0 && !(event.modifiers & Qt.ControlModifier) && event.text.charCodeAt(0) >= 32 && ls.typed.length < 256) {
            ls.typed += event.text;
            ls.lockUI.inputActive = true;
            idle.restart();
        }
    }
    // back to the resting look after 15 s with nothing typed
    Timer { id: idle; interval: 15000; onTriggered: if (!ls.lockUI.authenticating) { ls.typed = ""; ls.lockUI.inputActive = false; } }

    // a failed attempt: shake the ring and clear what was typed
    Connections {
        target: ls.lockUI
        function onFailedChanged() {
            if (ls.lockUI.failed) { ls.typed = ""; if (ls.anim !== "off") shakeAnim.restart(); }
        }
    }
    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: ls; property: "shake"; to: 1; duration: 60 }
        NumberAnimation { target: ls; property: "shake"; to: -1; duration: 90 }
        NumberAnimation { target: ls; property: "shake"; to: 0.6; duration: 80 }
        NumberAnimation { target: ls; property: "shake"; to: -0.3; duration: 70 }
        NumberAnimation { target: ls; property: "shake"; to: 0; duration: 60 }
    }

    // Caps Lock from Hyprland's keyboard list (any keyboard with it on)
    Timer { id: capsProbe; interval: 120; onTriggered: if (!capsProc.running) capsProc.running = true }
    Process {
        id: capsProc
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let d = JSON.parse(text), on = false;
                    for (let k of (d.keyboards || [])) if (k.capsLock) on = true;
                    ls.capsLock = on;
                } catch (e) {}
            }
        }
    }

    // ---- intro / outro -------------------------------------------------------------------------------------
    NumberAnimation { id: introAnim; target: ls; property: "intro"; from: 0; to: 1; duration: ls.dur(900); easing.type: Easing.OutCubic }
    Timer { id: introKick; interval: 350; onTriggered: if (!introAnim.running && ls.intro < 1) introAnim.start() }
    Component.onCompleted: {
        ls.readOptions();
        ls.restoreFocus();
        capsProc.running = true;
        if (ls.root.staticLock || ls.anim === "off" || ls.freezePath === "") { ls.intro = ls.anim === "off" ? 1 : ls.intro; introAnim.start(); }
        else introKick.start();   // wait (briefly) for the frozen desktop picture
    }

    onUnlockingChanged: {
        if (ls.unlocking) {
            introAnim.stop();
            ls.intro = 1;
            outroAnim.restart();
            unlockSafety.restart();
        }
    }
    SequentialAnimation {
        id: outroAnim
        NumberAnimation { target: ls; property: "outro"; from: 0; to: 1; duration: ls.dur(650); easing.type: Easing.InOutCubic }
        ScriptAction { script: ls.finishUnlock() }
    }
    Timer { id: unlockSafety; interval: 1400; onTriggered: ls.finishUnlock() }
    property bool _done: false
    function finishUnlock() {
        if (ls._done) return;
        ls._done = true;
        unlockSafety.stop();
        ls.typed = "";
        if (ls.previewMode) { ls.previewClose(); return; }
        ls.root.completeUnlock();
    }

    // ---- background ----------------------------------------------------------------------------------------
    Rectangle { anchors.fill: parent; color: ThemeBackend.crust }

    Item {
        id: bg
        anchors.fill: parent
        Image {
            id: wall
            anchors.fill: parent
            source: ls.wallpaperSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: false
            sourceSize.width: Math.round(ls.width * 0.5)   // it gets blurred anyway
            onStatusChanged: {
                if (status === Image.Error) {
                    let p = Wallpaper.getWallpaperPath(ls.screenName);
                    let fallback = (p && !/\.(mp4|mkv|mov|webm)$/i.test(p)) ? "file://" + p : "";
                    if (String(source) !== fallback) source = fallback;
                }
            }
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: wall
            autoPaddingEnabled: false
            blurEnabled: ls.blurLevel !== "off"
            blurMax: 64
            blur: (ls.blurLevel === "strong" ? 0.85 : 0.45) + (ls.active ? 0.15 : 0)
            Behavior on blur { NumberAnimation { duration: ls.dur(500); easing.type: Easing.OutCubic } }
            saturation: 0.15
            brightness: -0.08
            scale: 1.0 + 0.04 * (1 - ls.intro) + 0.03 * ls.outro
        }
        // accent glow from the lower right, a darker left side for the clock
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(ThemeBackend.crust, ls.active ? 0.62 : 0.5) }
                GradientStop { position: 0.55; color: Qt.alpha(ThemeBackend.crust, 0.2) }
                GradientStop { position: 1.0; color: Qt.alpha(ThemeBackend.crust, ls.active ? 0.45 : 0.3) }
            }
        }
        // soft accent glow behind the orbit
        Canvas {
            id: glow
            anchors.fill: parent
            opacity: ls.active ? 1 : 0.75
            Behavior on opacity { NumberAnimation { duration: ls.dur(500) } }
            readonly property color c: ThemeBackend.mauve
            onCChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                let ctx = getContext("2d");
                ctx.reset();
                let cx = width * 0.68, cy = height * 0.46, r = height * 0.75;
                let g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
                g.addColorStop(0, Qt.rgba(glow.c.r, glow.c.g, glow.c.b, 0.26));
                g.addColorStop(0.45, Qt.rgba(glow.c.r, glow.c.g, glow.c.b, 0.08));
                g.addColorStop(1, Qt.rgba(glow.c.r, glow.c.g, glow.c.b, 0));
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, width, height);
            }
        }
        opacity: 1 - ls.outro
    }

    // frozen desktop: shown first, then dissolves into the lock
    Image {
        id: frozen
        anchors.fill: parent
        source: ls.freezePath
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: false
        visible: opacity > 0.01 && status === Image.Ready
        opacity: 1 - Math.min(1, ls.intro * 1.6)
        scale: 1 + 0.03 * ls.intro
        onStatusChanged: if (status === Image.Ready && !introAnim.running && ls.intro < 1) { introKick.stop(); introAnim.start(); }
    }

    // clicking anywhere focuses the lock (and wakes it from resting)
    MouseArea {
        anchors.fill: parent
        enabled: !ls.unlocking
        onPressed: ls.restoreFocus()
    }

    // ---- content ---------------------------------------------------------------------------------------------
    Item {
        id: content
        anchors.fill: parent
        opacity: Math.max(0, Math.min(1, (ls.intro - 0.25) / 0.75)) * (1 - ls.outro)
        transform: Translate { y: (1 - ls.intro) * ls.s(40) - ls.outro * ls.s(20) }

        // ---------- clock + date + greeting ----------
        Column {
            id: clockCol
            anchors.left: parent.left
            anchors.leftMargin: ls.s(150)
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -ls.s(40)
            spacing: ls.s(6)
            opacity: ls.active ? 0.6 : 1
            Behavior on opacity { NumberAnimation { duration: ls.dur(400) } }

            readonly property var now: (typeof DateTime !== "undefined" && DateTime.now) ? DateTime.now : new Date()
            readonly property bool h12: typeof DateTime !== "undefined" && DateTime.is12Hour
            readonly property string hh: {
                let h = clockCol.now.getHours();
                if (clockCol.h12) { h = h % 12; if (h === 0) h = 12; return String(h); }
                return (h < 10 ? "0" : "") + h;
            }
            readonly property string mm: { let m = clockCol.now.getMinutes(); return (m < 10 ? "0" : "") + m; }

            Column {
                visible: ls.clockStyle !== "inline"
                spacing: -ls.s(95)
                Text { text: clockCol.hh; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(250); font.weight: Font.Black; color: ThemeBackend.mauve; font.letterSpacing: -ls.s(6) }
                Text { text: clockCol.mm; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(250); font.weight: Font.Light; color: ThemeBackend.text; font.letterSpacing: -ls.s(6) }
            }
            Row {
                visible: ls.clockStyle === "inline"
                spacing: ls.s(6)
                Text { text: clockCol.hh; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(200); font.weight: Font.Black; color: ThemeBackend.mauve }
                Text { text: ":"; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(200); font.weight: Font.Light; color: Qt.alpha(ThemeBackend.text, 0.6) }
                Text { text: clockCol.mm; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(200); font.weight: Font.Light; color: ThemeBackend.text }
            }
            Text {
                visible: clockCol.h12
                text: clockCol.now.getHours() < 12 ? "AM" : "PM"
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(26); font.weight: Font.Bold; color: Qt.alpha(ThemeBackend.text, 0.7)
            }
            Item { width: 1; height: ls.s(14) }
            Row {
                spacing: ls.s(14)
                Rectangle { width: ls.s(6); height: ls.s(34); radius: ls.s(3); color: ThemeBackend.mauve; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: Qt.formatDate(clockCol.now, "dddd d MMMM")
                    font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(34); font.weight: Font.DemiBold; color: ThemeBackend.text
                }
            }
            Text {
                visible: ls.showGreeting
                leftPadding: ls.s(20)
                text: {
                    let h = clockCol.now.getHours();
                    let part = h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
                    let n = String(SystemInfo.username || "");
                    return part + (n ? ", " + n.charAt(0).toUpperCase() + n.slice(1) : "");
                }
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(22); color: ThemeBackend.subtext0
            }
        }

        // ---------- the orbit ----------
        Item {
            id: orbit
            readonly property real ringR: ls.s(170)
            width: ringR * 2 + ls.s(60); height: width
            x: parent.width * 0.68 - width / 2 + ls.shake * ls.s(18)
            y: parent.height * 0.46 - height / 2
            scale: (ls.active ? 1.06 : 1.0) * (1 + 0.5 * ls.outro)
            Behavior on scale { enabled: !ls.unlocking; NumberAnimation { duration: ls.dur(450); easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

            readonly property color ringColour: ls.lockUI.failed && !ls.active ? ThemeBackend.red
                : (ls.lockUI.fpState === "success" || ls.unlocking) ? ThemeBackend.green : ThemeBackend.mauve

            // soft halo
            Rectangle {
                anchors.centerIn: parent
                width: orbit.ringR * 2 + ls.s(70); height: width; radius: width / 2
                color: "transparent"
                border.width: ls.s(30)
                border.color: Qt.alpha(orbit.ringColour, ls.active ? 0.12 : 0.06)
                Behavior on border.color { ColorAnimation { duration: ls.dur(300) } }
            }
            // ring
            Rectangle {
                id: ring
                anchors.centerIn: parent
                width: orbit.ringR * 2; height: width; radius: width / 2
                color: "transparent"
                border.width: ls.s(3)
                border.color: Qt.alpha(orbit.ringColour, ls.active ? 0.8 : 0.45)
                Behavior on border.color { ColorAnimation { duration: ls.dur(300) } }
            }
            // checking: an arc sweeps round the ring
            Item {
                anchors.centerIn: parent
                width: ring.width; height: ring.height
                visible: ls.lockUI.authenticating && !ls.unlocking
                RotationAnimation on rotation { from: 0; to: 360; duration: 1100; loops: Animation.Infinite; running: ls.lockUI.authenticating && !ls.unlocking }
                Repeater {
                    model: 10
                    delegate: Rectangle {
                        required property int index
                        readonly property real a: (index * 6 - 90) * Math.PI / 180
                        width: ls.s(9) - index * ls.s(0.6); height: width; radius: width / 2
                        x: ring.width / 2 + Math.cos(a) * orbit.ringR - width / 2
                        y: ring.height / 2 + Math.sin(a) * orbit.ringR - height / 2
                        color: ThemeBackend.mauve
                        opacity: 1 - index * 0.09
                    }
                }
            }
            // seconds hand: a dot that goes round once a minute
            Rectangle {
                id: secDot
                visible: ls.showSeconds && !ls.lockUI.authenticating
                property real a: 0
                width: ls.s(12); height: width; radius: width / 2
                color: ThemeBackend.mauve
                x: orbit.width / 2 + Math.cos(a) * orbit.ringR - width / 2
                y: orbit.height / 2 + Math.sin(a) * orbit.ringR - height / 2
                opacity: ls.active ? 0.35 : 0.9
                Behavior on opacity { NumberAnimation { duration: ls.dur(300) } }
                Timer {
                    interval: ls.anim === "full" ? 50 : 1000
                    repeat: true
                    running: secDot.visible && ls.visible
                    triggeredOnStart: true
                    onTriggered: { let d = new Date(); secDot.a = ((d.getSeconds() + d.getMilliseconds() / 1000) / 60) * Math.PI * 2 - Math.PI / 2; }
                }
            }
            // typed characters as beads on the ring
            Repeater {
                model: Math.min(ls.typed.length, 40)
                delegate: Rectangle {
                    id: bead
                    required property int index
                    readonly property int n: Math.min(ls.typed.length, 40)
                    readonly property real step: (Math.PI * 2) / Math.max(16, n)
                    readonly property real a: -Math.PI / 2 + index * step
                    width: ls.s(16); height: width; radius: width / 2
                    x: orbit.width / 2 + Math.cos(a) * orbit.ringR - width / 2
                    y: orbit.height / 2 + Math.sin(a) * orbit.ringR - height / 2
                    color: orbit.ringColour
                    border.width: ls.s(2); border.color: Qt.lighter(orbit.ringColour, 1.35)
                    scale: 0
                    Component.onCompleted: scale = 1
                    Behavior on scale { NumberAnimation { duration: ls.dur(220); easing.type: Easing.OutBack; easing.overshoot: 3 } }
                    Behavior on x { NumberAnimation { duration: ls.dur(160); easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: ls.dur(160); easing.type: Easing.OutCubic } }
                }
            }
            // picture
            Rectangle {
                id: face
                anchors.centerIn: parent
                width: orbit.ringR * 2 - ls.s(56); height: width; radius: width / 2
                color: Qt.alpha(ThemeBackend.surface0, 0.9)
                border.width: ls.s(2); border.color: Qt.alpha(ThemeBackend.text, 0.12)
                Image {
                    id: avatar
                    anchors.fill: parent
                    anchors.margins: ls.s(4)
                    visible: false
                    source: ls.showAvatar && SystemInfo.avatarPath !== "" ? (SystemInfo.avatarPath.startsWith("file://") ? SystemInfo.avatarPath : "file://" + SystemInfo.avatarPath) : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: width * 2
                }
                Rectangle { id: faceMask; anchors.fill: avatar; radius: width / 2; visible: false; layer.enabled: true }
                MultiEffect {
                    anchors.fill: avatar
                    source: avatar
                    maskEnabled: true
                    maskSource: faceMask
                    visible: avatar.status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: avatar.status !== Image.Ready
                    text: String(SystemInfo.username || "?").charAt(0).toUpperCase()
                    font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(110); font.weight: Font.Black
                    color: ThemeBackend.mauve
                }
            }
        }

        // ---------- name, status, hints under the orbit ----------
        Column {
            anchors.horizontalCenter: orbit.horizontalCenter
            anchors.horizontalCenterOffset: -ls.shake * ls.s(18)
            anchors.top: orbit.bottom
            anchors.topMargin: ls.s(10)
            spacing: ls.s(12)

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: { let n = String(SystemInfo.username || ""); return n ? n.charAt(0).toUpperCase() + n.slice(1) : "User"; }
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(32); font.weight: Font.Bold; color: ThemeBackend.text
            }
            Text {
                id: status
                anchors.horizontalCenter: parent.horizontalCenter
                readonly property bool bad: ls.lockUI.failed || ls.lockedOut
                text: {
                    if (ls.unlocking) return "Welcome back";
                    if (ls.lockedOut) return ls.lockUI.statusText || "Too many attempts. Wait a moment";
                    if (ls.lockUI.authenticating) return "Checking…";
                    if (ls.lockUI.failed && !ls.active) return "That password didn't work. Try again";
                    if (ls.active) return ls.typed.length + (ls.typed.length === 1 ? " character" : " characters") + " · Enter to unlock";
                    if (ls.root.fingerprintAvailable) return "Touch the fingerprint reader or type your password";
                    return "Type your password to unlock";
                }
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(18); font.weight: Font.DemiBold
                color: status.bad && !ls.active ? ThemeBackend.red : ThemeBackend.subtext0
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: ls.s(8)
                Repeater {
                    model: {
                        let out = [];
                        if (ls.capsLock) out.push({ icon: "󰘲", text: "Caps Lock is on", warn: true });
                        if (KeyboardLayout.layout && KeyboardLayout.layout !== "") out.push({ icon: "󰌌", text: KeyboardLayout.layout, warn: false });
                        if (ls.root.fingerprintAvailable && ls.lockUI.fpState !== "ready") out.push({ icon: "󰈷", text: ls.lockUI.fpLabel, warn: ls.lockUI.fpState === "failed" || ls.lockUI.fpState === "blocked" });
                        return out;
                    }
                    delegate: Rectangle {
                        id: pill
                        required property var modelData
                        height: ls.s(32); width: pillRow.implicitWidth + ls.s(26); radius: height / 2
                        color: pill.modelData.warn ? Qt.alpha(ThemeBackend.peach, 0.2) : Qt.alpha(ThemeBackend.base, 0.55)
                        border.width: ls.s(1); border.color: pill.modelData.warn ? Qt.alpha(ThemeBackend.peach, 0.6) : Qt.alpha(ThemeBackend.text, 0.12)
                        Row {
                            id: pillRow
                            anchors.centerIn: parent
                            spacing: ls.s(8)
                            Text { text: pill.modelData.icon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(15); color: pill.modelData.warn ? ThemeBackend.peach : ThemeBackend.subtext0; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: pill.modelData.text; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(14); font.weight: Font.DemiBold; color: pill.modelData.warn ? ThemeBackend.peach : ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
            }
        }

        // ---------- bottom bar ----------
        // music
        Rectangle {
            id: media
            readonly property var player: MprisController.activePlayer
            visible: ls.showMedia && player !== null && MprisController.trackTitle !== ""
            anchors.left: parent.left; anchors.bottom: parent.bottom
            anchors.leftMargin: ls.s(150); anchors.bottomMargin: ls.s(70)
            width: ls.s(520); height: ls.s(104)
            radius: Math.max(ThemeBackend.borderRadius, ls.s(16))
            color: Qt.alpha(ThemeBackend.base, 0.6)
            border.width: ls.s(1); border.color: Qt.alpha(ThemeBackend.mauve, 0.3)
            Rectangle {
                id: art
                x: ls.s(14); anchors.verticalCenter: parent.verticalCenter
                width: ls.s(76); height: width; radius: ls.s(10)
                color: Qt.alpha(ThemeBackend.mauve, 0.2)
                clip: true
                Image { anchors.fill: parent; source: MprisController.currentArtUrl || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: ls.s(160) }
            }
            Column {
                anchors.left: art.right; anchors.leftMargin: ls.s(14)
                anchors.right: controls.left; anchors.rightMargin: ls.s(10)
                anchors.verticalCenter: parent.verticalCenter
                spacing: ls.s(4)
                Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackTitle; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(18); font.weight: Font.Bold; color: ThemeBackend.text }
                Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackArtist; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(14); color: ThemeBackend.subtext0 }
            }
            Row {
                id: controls
                anchors.right: parent.right; anchors.rightMargin: ls.s(14)
                anchors.verticalCenter: parent.verticalCenter
                spacing: ls.s(4)
                Repeater {
                    model: [
                        { icon: "󰒮", act: "prev" },
                        { icon: MprisController.isPlaying ? "󰏤" : "󰐊", act: "play" },
                        { icon: "󰒭", act: "next" }
                    ]
                    delegate: Rectangle {
                        id: mb
                        required property var modelData
                        width: mb.modelData.act === "play" ? ls.s(50) : ls.s(40); height: width; radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: mb.modelData.act === "play" ? ThemeBackend.mauve : (mbMouse.containsMouse ? Qt.alpha(ThemeBackend.text, 0.12) : "transparent")
                        Text { anchors.centerIn: parent; text: mb.modelData.icon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(20); color: mb.modelData.act === "play" ? ThemeBackend.crust : ThemeBackend.text }
                        scale: mbMouse.pressed ? 0.9 : 1
                        Behavior on scale { NumberAnimation { duration: 90 } }
                        MouseArea {
                            id: mbMouse
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                let p = media.player;
                                if (!p) return;
                                if (mb.modelData.act === "play") p.togglePlaying();
                                else if (mb.modelData.act === "next") p.next();
                                else p.previous();
                                ls.restoreFocus();
                            }
                        }
                    }
                }
            }
        }

        // hint
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(38)
            text: ls.active ? "Enter to unlock · Esc to clear" : (ls.previewMode ? "Preview: nothing is locked. Any password works, type \"wrong\" to see a failed attempt, Esc twice closes" : "")
            font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(14); color: Qt.alpha(ThemeBackend.text, 0.55)
        }

        // weather + power
        Row {
            anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.rightMargin: ls.s(150); anchors.bottomMargin: ls.s(70)
            spacing: ls.s(10)

            Rectangle {
                visible: ls.showWeather && Weather.currentTempFormatted !== "--°" && Weather.currentTempFormatted !== ""
                height: ls.s(56); width: wRow.implicitWidth + ls.s(32); radius: height / 2
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.alpha(ThemeBackend.base, 0.6)
                border.width: ls.s(1); border.color: Qt.alpha(ThemeBackend.text, 0.1)
                Row {
                    id: wRow
                    anchors.centerIn: parent
                    spacing: ls.s(10)
                    Text { text: Weather.currentIcon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(22); color: ThemeBackend.mauve; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: Weather.currentTempFormatted; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(20); font.weight: Font.Bold; color: ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            Rectangle {
                visible: !SysData.isDesktop
                height: ls.s(56); width: bRow.implicitWidth + ls.s(32); radius: height / 2
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.alpha(ThemeBackend.base, 0.6)
                border.width: ls.s(1); border.color: Qt.alpha(ThemeBackend.text, 0.1)
                Row {
                    id: bRow
                    anchors.centerIn: parent
                    spacing: ls.s(8)
                    Text { text: SysData.batteryIcon || "󰁹"; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(20); color: SysData.isCharging ? ThemeBackend.green : ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: SysData.batteryCapacity + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(18); font.weight: Font.Bold; color: ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            // power: suspend straight away; restart and shut down ask for a second click
            Rectangle {
                id: powerBar
                height: ls.s(56); width: pRow.implicitWidth + ls.s(12); radius: height / 2
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.alpha(ThemeBackend.base, 0.6)
                border.width: ls.s(1); border.color: Qt.alpha(ThemeBackend.text, 0.1)
                property string armed: ""
                Timer { id: disarm; interval: 3500; onTriggered: powerBar.armed = "" }
                Row {
                    id: pRow
                    anchors.centerIn: parent
                    spacing: ls.s(4)
                    Repeater {
                        model: [
                            { act: "suspend", icon: "󰤄", label: "Sleep", confirm: false },
                            { act: "reboot", icon: "󰜉", label: "Restart?", confirm: true },
                            { act: "poweroff", icon: "󰐥", label: "Shut down?", confirm: true }
                        ]
                        delegate: Rectangle {
                            id: pb
                            required property var modelData
                            readonly property bool armed: powerBar.armed === pb.modelData.act
                            height: ls.s(44)
                            width: pb.armed ? pbLabel.implicitWidth + ls.s(60) : ls.s(44)
                            Behavior on width { NumberAnimation { duration: ls.dur(200); easing.type: Easing.OutCubic } }
                            radius: height / 2
                            color: pb.armed ? (pb.modelData.act === "poweroff" ? ThemeBackend.red : ThemeBackend.mauve)
                                 : (pbMouse.containsMouse ? Qt.alpha(ThemeBackend.text, 0.12) : "transparent")
                            clip: true
                            Row {
                                anchors.centerIn: parent
                                spacing: ls.s(8)
                                Text { text: pb.modelData.icon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(20); color: pb.armed ? ThemeBackend.crust : (pb.modelData.act === "poweroff" ? ThemeBackend.red : ThemeBackend.text); anchors.verticalCenter: parent.verticalCenter }
                                Text { id: pbLabel; visible: pb.armed; text: pb.modelData.label; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(15); font.weight: Font.Bold; color: ThemeBackend.crust; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea {
                                id: pbMouse
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                enabled: !ls.unlocking
                                onClicked: {
                                    ls.restoreFocus();
                                    if (pb.modelData.confirm && !pb.armed) { powerBar.armed = pb.modelData.act; disarm.restart(); return; }
                                    powerBar.armed = "";
                                    if (ls.previewMode) { previewToast.show(pb.modelData.act === "suspend" ? "Would go to sleep" : pb.modelData.act === "reboot" ? "Would restart" : "Would shut down"); return; }
                                    if (pb.modelData.act === "suspend") ls.suspendProcess.running = true;
                                    else if (pb.modelData.act === "reboot") ls.reloadProcess.running = true;
                                    else ls.poweroffProcess.running = true;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // preview only: shows what a power button would have done
    Rectangle {
        id: previewToast
        visible: opacity > 0.01
        opacity: 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: ls.s(60)
        height: ls.s(48); width: toastTxt.implicitWidth + ls.s(40); radius: height / 2
        color: ThemeBackend.mauve
        Text { id: toastTxt; anchors.centerIn: parent; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(17); font.weight: Font.Bold; color: ThemeBackend.crust }
        function show(t) { toastTxt.text = t; opacity = 1; toastHide.restart(); }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Timer { id: toastHide; interval: 1800; onTriggered: previewToast.opacity = 0 }
    }
}
