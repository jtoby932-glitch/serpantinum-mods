import QtQuick
import QtQuick.Effects
import Quickshell
import "../"

// lock-styles: "Signal". An old phosphor terminal in your accent, seen on a CRT (shaders/crt.frag).
//   locking   the tube switches on (a dot, a line, the picture) and a session log types itself out
//   typing    every key adds a * to the prompt and the picture flickers
//   wrong     ACCESS DENIED: the picture tears and splits into colours, then steadies
//   unlock    ACCESS GRANTED, then the tube switches off (the picture squashes to a line, then a dot) and
//             your desktop is there
LockKit {
    id: ls
    outroMs: 1250
    introMs: 1100

    readonly property color phos: ThemeBackend.mauve
    readonly property color dimPhos: Qt.darker(ThemeBackend.mauve, 1.9)
    readonly property string mono: "CaskaydiaCove NFM"
    readonly property real fpx: ls.s(22)
    property real time: 0
    NumberAnimation on time { from: 0; to: 100000; duration: 100000000; loops: Animation.Infinite; running: !ls.still }
    property real glitch: 0
    property real flick: 0
    property bool denied: false
    // the picture: on with the intro; after "ACCESS GRANTED" (the first 35% of the outro) it switches off
    readonly property real power: ls.unlocking ? 1 - ls.inC(ls.seg(ls.outro, 0.35, 1)) : ls.intro

    onKeyAdded: if (!ls.still) flickAnim.restart()
    onWrong: { ls.denied = true; deniedTimer.restart(); if (!ls.still) glitchAnim.restart(); }
    Timer { id: deniedTimer; interval: 1500; onTriggered: ls.denied = false }
    SequentialAnimation {
        id: flickAnim
        NumberAnimation { target: ls; property: "flick"; to: 1; duration: 30 }
        NumberAnimation { target: ls; property: "flick"; to: 0; duration: 160 }
    }
    SequentialAnimation {
        id: glitchAnim
        NumberAnimation { target: ls; property: "glitch"; to: 1; duration: 60 }
        PauseAnimation { duration: 450 }
        NumberAnimation { target: ls; property: "glitch"; to: 0; duration: 900; easing.type: Easing.OutCubic }
    }
    // a random small glitch now and then
    Timer {
        interval: 6000 + Math.random() * 5000; repeat: true
        running: !ls.calm && !ls.unlocking
        onTriggered: { ls.glitch = 0.35; smallGlitch.restart(); interval = 6000 + Math.random() * 8000; }
    }
    NumberAnimation { id: smallGlitch; target: ls; property: "glitch"; to: 0; duration: 260 }

    // the session log, typed out after the tube comes on
    readonly property var logLines: {
        let u = String(SystemInfo.username || "user"), h = String(SystemInfo.hostname || "serpantinum");
        let out = [
            "SERPANTINUM SECURE TERMINAL  //  " + h.toUpperCase(),
            "",
            "> session " + u + "@" + h + " locked " + Qt.formatDateTime(ls.lockedAt, "HH:mm:ss"),
            "> kernel " + String(SystemInfo.kernelVersion || "linux") + "   uptime " + String(SystemInfo.uptime || "-"),
        ];
        if (ls.showWeather && Weather.currentTempFormatted !== "--°" && Weather.currentTempFormatted !== "")
            out.push("> outside " + Weather.currentTempFormatted);
        if (ls.showMedia && MprisController.trackTitle !== "")
            out.push("> playing " + MprisController.trackArtist + " - " + MprisController.trackTitle);
        return out;
    }
    property var lockedAt: new Date()
    property int shownChars: 0
    readonly property int totalChars: { let n = 0; for (let l of ls.logLines) n += l.length + 1; return n; }
    Timer {
        interval: 14; repeat: true
        running: ls.intro > 0.85 && ls.shownChars < ls.totalChars
        onTriggered: ls.shownChars = Math.min(ls.totalChars, ls.shownChars + 3)
    }
    Component.onCompleted: if (ls.still) ls.shownChars = 100000
    function logText() {
        let left = ls.shownChars, out = [];
        for (let l of ls.logLines) {
            if (left <= 0) break;
            out.push(l.slice(0, left)); left -= l.length + 1;
        }
        return out.join("\n");
    }
    property bool cursorOn: true
    Timer { interval: 530; repeat: true; running: !ls.still; onTriggered: ls.cursorOn = !ls.cursorOn }

    Rectangle { anchors.fill: parent; color: "black" }
    // your desktop, there when the tube goes off
    Image {
        anchors.fill: parent
        source: ls.desktopSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: ls.outro > 0.9
        opacity: ls.seg(ls.outro, 0.9, 1)
    }
    // the frozen desktop before the tube comes on
    Image {
        anchors.fill: parent
        source: ls.freezePath
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: ls.intro < 0.05 && status === Image.Ready
        onStatusChanged: if (status === Image.Ready) ls.frozenReady()
    }

    // ---- the screen's content -----------------------------------------------------------------------------------
    Item {
        id: screen
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.darker(ls.phos, 9) }
                GradientStop { position: 1; color: Qt.darker(ls.phos, 14) }
            }
        }
        Text {
            x: ls.s(90); y: ls.s(80)
            width: ls.width * 0.6
            text: ls.logText()
            font.family: ls.mono; font.pixelSize: ls.fpx
            color: ls.phos
            lineHeight: 1.25
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: ls.phos; shadowBlur: 0.5; shadowOpacity: 0.8; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
        }
        // the clock
        Text {
            id: bigClock
            anchors.right: parent.right; anchors.rightMargin: ls.s(110)
            y: ls.s(64)
            text: ls.hh + (ls.cursorOn || ls.still ? ":" : " ") + ls.mm
            font.family: ls.mono; font.pixelSize: ls.s(200); font.weight: Font.Bold
            color: ls.phos
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: ls.phos; shadowBlur: 0.9; shadowOpacity: 0.9; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
        }
        Text {
            anchors.right: bigClock.right
            anchors.top: bigClock.bottom
            text: Qt.formatDateTime(ls.now, "dddd yyyy-MM-dd").toUpperCase() + (ls.showSeconds ? "  ·  " + ls.ss : "")
            font.family: ls.mono; font.pixelSize: ls.s(24); font.letterSpacing: ls.s(4)
            color: ls.dimPhos.valid ? Qt.lighter(ls.dimPhos, 1.5) : ls.phos
        }
        // the prompt
        Column {
            x: ls.s(90)
            y: ls.height * 0.62
            spacing: ls.s(10)
            Text {
                text: String(SystemInfo.username || "user") + "@" + String(SystemInfo.hostname || "serpantinum") + ":~$ unlock"
                font.family: ls.mono; font.pixelSize: ls.s(30)
                color: ls.phos
            }
            Text {
                readonly property string stars: "*".repeat(Math.min(ls.count, 40))
                text: "password: " + stars + ((ls.cursorOn && !ls.authenticating) || ls.still ? "█" : " ")
                font.family: ls.mono; font.pixelSize: ls.s(44); font.weight: Font.Bold
                color: ls.phos
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: ls.phos; shadowBlur: 0.6; shadowOpacity: 0.9; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            }
            Text {
                text: ls.authenticating ? "checking" + ".".repeat(1 + Math.floor(ls.time * 3) % 3)
                    : ls.lockedOut ? "! " + (ls.lockUI.statusText || "too many attempts, wait") .toLowerCase()
                    : ls.capsLock && ls.active ? "! caps lock is on"
                    : ls.root.fingerprintAvailable && ls.lockUI.fpState === "ready" ? "or touch the fingerprint sensor" : "enter to submit  ·  esc to clear"
                font.family: ls.mono; font.pixelSize: ls.s(20)
                color: ls.lockedOut ? ThemeBackend.red : Qt.lighter(ls.dimPhos, 1.6)
            }
        }
        // ACCESS DENIED / GRANTED
        Rectangle {
            anchors.centerIn: parent
            visible: ls.denied || ls.unlocking
            width: banner.implicitWidth + ls.s(80); height: banner.implicitHeight + ls.s(40)
            color: ls.unlocking ? ThemeBackend.green : ThemeBackend.red
            Text {
                id: banner
                anchors.centerIn: parent
                text: ls.unlocking ? "ACCESS GRANTED" : "ACCESS DENIED"
                font.family: ls.mono; font.pixelSize: ls.s(84); font.weight: Font.Black; font.letterSpacing: ls.s(6)
                color: "black"
            }
        }
    }
    ShaderEffectSource { id: screenTex; sourceItem: screen; hideSource: true; live: true; visible: false }
    ShaderEffect {
        anchors.fill: parent
        property var src: screenTex
        property real time: ls.time
        property real glitch: ls.glitch
        property real flick: ls.flick
        property real power: ls.power
        property real lines: ls.height / 3
        property color tint: ls.phos
        transform: Translate { x: ls.shake * ls.s(20) }
        fragmentShader: Qt.resolvedUrl("shaders/crt.frag.qsb")
    }

    MouseArea { anchors.fill: parent; enabled: !ls.unlocking; onPressed: ls.restoreFocus() }

    // controls (outside the tube so they stay sharp and clickable)
    Item {
        anchors.fill: parent
        opacity: ls.seg(ls.power, 0.85, 1)
        LockKitMedia { kit: ls; round: 0; fontFamily: ls.mono; fill: Qt.alpha("black", 0.6); ink: ls.phos; sub: Qt.lighter(ls.dimPhos, 1.6); accent: ls.phos
            x: ls.s(90); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(60) }
        LockKitPower { kit: ls; round: 0; fontFamily: ls.mono; fill: Qt.alpha("black", 0.6); ink: ls.phos; accent: ls.phos
            anchors.right: parent.right; anchors.rightMargin: ls.s(90); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(64) }
    }
}
