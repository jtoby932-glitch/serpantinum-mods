import QtQuick
import QtQuick.Effects
import QtQuick.Particles
import QtQuick.Window
import Quickshell
import "../"

// lock-styles: "Nebula". Deep space in your accent, and the time drawn in drifting stardust (QtQuick.Particles).
//   locking   the dust gathers out of nothing into the clock
//   typing    every key lights a new star below the clock and joins it to the last: your password draws a
//             constellation. A puff of sparks comes off each new star
//   wrong     turbulence tears the clock's dust apart and the constellation fades, then it all settles back
//   unlock    every particle is flung outwards as the sky dissolves into your desktop (a jump to warp)
LockKit {
    id: ls
    outroMs: 1300
    introMs: 1400

    readonly property color acc: ThemeBackend.mauve
    readonly property color acc2: Qt.hsla((ThemeBackend.mauve.hslHue + 0.12) % 1, Math.max(0.35, ThemeBackend.mauve.hslSaturation), 0.7, 1)
    readonly property real cx: ls.width / 2
    readonly property real clockY: ls.height * 0.2
    property string maskUrl: ""
    property real storm: 0
    onWrong: stormAnim.restart()
    SequentialAnimation {
        id: stormAnim
        NumberAnimation { target: ls; property: "storm"; to: 1; duration: 80 }
        PauseAnimation { duration: 400 }
        NumberAnimation { target: ls; property: "storm"; to: 0; duration: 1200; easing.type: Easing.InOutCubic }
    }

    // where the constellation's stars go (fixed per lock, so backspace takes the last one back)
    property int seed: Math.floor(Math.random() * 100000)
    function rnd(i) { let x = Math.sin((i + ls.seed) * 78.233) * 43758.5453; return x - Math.floor(x); }
    function starAt(i) {
        let n = Math.max(8, ls.count);
        let span = Math.min(ls.width * 0.5, ls.s(70) * n);
        let x = ls.cx - span / 2 + (i + 0.5) / n * span + (ls.rnd(i * 3) - 0.5) * ls.s(30);
        let y = ls.height * 0.68 + Math.sin(i * 1.7 + ls.rnd(i)) * ls.s(36);
        return Qt.point(x, y);
    }
    onKeyAdded: { let p = ls.starAt(ls.count - 1); sparks.burst(30, p.x, p.y); lines.requestPaint(); }
    onKeyRemoved: lines.requestPaint()
    onCleared: lines.requestPaint()
    onCountChanged: lines.requestPaint()

    // ---- the sky -----------------------------------------------------------------------------------------------------
    Rectangle { anchors.fill: parent; color: "#05060a" }
    Image {
        anchors.fill: parent
        source: ls.desktopSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: ls.outro > 0.35
        opacity: ls.seg(ls.outro, 0.35, 1)
        scale: 1.15 - 0.15 * ls.outC(ls.seg(ls.outro, 0.35, 1))
    }
    Item {
        anchors.fill: parent
        opacity: 1 - ls.seg(ls.outro, 0.3, 0.9)
        Image {
            id: wall
            anchors.fill: parent
            source: ls.wallpaperSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: false; cache: false
            sourceSize.width: Math.round(ls.width * 0.25)
            visible: false
            onStatusChanged: if (status === Image.Error) { let f = ls.wallpaperFallback(); if (String(source) !== f) source = f; }
        }
        // the wallpaper becomes the nebula: blurred to clouds, darkened, pushed towards your accent
        MultiEffect {
            anchors.fill: parent
            source: wall
            autoPaddingEnabled: false
            blurEnabled: true; blurMax: 64; blur: 1.0
            saturation: 0.4
            brightness: -0.55
            colorization: 0.45
            colorizationColor: ls.acc
            opacity: 0.85
            scale: 1.1 + 0.08 * Math.sin(drift.t * Math.PI * 2)
            rotation: 3 * Math.sin(drift.t * Math.PI * 2)
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha("#05060a", 0.25) }
                GradientStop { position: 0.6; color: Qt.alpha("#05060a", 0.55) }
                GradientStop { position: 1; color: Qt.alpha("#05060a", 0.85) }
            }
        }
    }
    Item { id: drift; property real t: 0; NumberAnimation on t { from: 0; to: 1; duration: 60000; loops: Animation.Infinite; running: !ls.calm } }
    Image {
        anchors.fill: parent
        source: ls.freezePath
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: opacity > 0.01 && status === Image.Ready
        opacity: 1 - Math.min(1, ls.intro * 1.6)
        onStatusChanged: if (status === Image.Ready) ls.frozenReady()
    }

    // ---- the clock's shape, grabbed to an image the dust is emitted from -----------------------------------------------
    Text {
        id: clockSrc
        x: -ls.width * 3                     // off screen; only its picture is used
        text: ls.hh + ":" + ls.mm
        font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(260); font.weight: Font.Black
        color: "white"
        function regrab() { if (clockSrc.Window.window) clockSrc.grabToImage(function (r) { ls.maskUrl = r.url; }); }
        onTextChanged: Qt.callLater(clockSrc.regrab)
    }
    // the item only gets a window once the lock surface shows it: try until the first grab works
    Timer { interval: 150; repeat: true; running: ls.maskUrl === ""; onTriggered: clockSrc.regrab() }

    ParticleSystem {
        id: sys
        anchors.fill: parent
        running: true
        opacity: 1 - ls.seg(ls.outro, 0.6, 1)
        // the jump to warp: the whole field rushes past
        transform: Scale { origin.x: ls.cx; origin.y: ls.height * 0.4; xScale: 1 + 5 * ls.inC(ls.outro); yScale: xScale }

        ImageParticle {
            groups: ["dust"]
            source: "qrc:///particleresources/glowdot.png"
            color: Qt.lighter(ls.acc, 1.35)
            colorVariation: 0.12
            alpha: 0.9
            entryEffect: ImageParticle.Fade
        }
        ImageParticle {
            groups: ["stars"]
            source: "qrc:///particleresources/star.png"
            color: "white"
            alpha: 0.6
            colorVariation: 0.2
            entryEffect: ImageParticle.Fade
        }
        ImageParticle {
            groups: ["sparks"]
            source: "qrc:///particleresources/glowdot.png"
            color: ls.acc2
            alpha: 0.9
            colorVariation: 0.2
        }

        // the clock in dust
        Emitter {
            group: "dust"
            x: ls.cx - clockSrc.width / 2; y: ls.clockY
            width: clockSrc.width; height: clockSrc.height
            enabled: ls.maskUrl !== "" && !ls.unlocking
            shape: MaskShape { source: ls.maskUrl }
            emitRate: (ls.calm ? 1800 : 3200) * Math.max(0.05, ls.intro)
            lifeSpan: 1500; lifeSpanVariation: 500
            size: ls.s(7); sizeVariation: ls.s(4); endSize: ls.s(2)
            velocity: AngleDirection { angleVariation: 360; magnitude: ls.s(4); magnitudeVariation: ls.s(4) }
        }
        // the far stars drifting by
        Emitter {
            group: "stars"
            anchors.fill: parent
            emitRate: 14
            lifeSpan: 9000; lifeSpanVariation: 3000
            size: ls.s(10); sizeVariation: ls.s(8)
            velocity: AngleDirection { angle: 200; angleVariation: 20; magnitude: ls.s(8); magnitudeVariation: ls.s(6) }
        }
        // sparks off each new constellation star (burst by keyAdded)
        Emitter {
            id: sparks
            group: "sparks"
            width: 2; height: 2
            enabled: false
            lifeSpan: 900; lifeSpanVariation: 300
            size: ls.s(9); endSize: 0; sizeVariation: ls.s(4)
            velocity: AngleDirection { angleVariation: 360; magnitude: ls.s(90); magnitudeVariation: ls.s(60) }
            acceleration: PointDirection { y: ls.s(40) }
        }

        // a wrong password: a storm through the dust
        Turbulence {
            groups: ["dust"]
            anchors.fill: parent
            enabled: ls.storm > 0.01
            strength: ls.storm * ls.s(900)
        }
        // unlocking: everything flung outwards from the middle
        Attractor {
            groups: ["dust", "stars", "sparks"]
            anchors.fill: parent
            enabled: ls.unlocking
            pointX: ls.cx; pointY: ls.height / 2
            strength: -ls.s(5000) * (0.2 + ls.outro)
            affectedParameter: Attractor.Acceleration
            proportionalToDistance: Attractor.Constant
        }
        // a gentle pull keeping the dust near its letters
        Friction { groups: ["dust"]; anchors.fill: parent; factor: 0.6; enabled: !ls.unlocking && ls.storm < 0.01 }
    }

    // ---- the constellation (your password) -----------------------------------------------------------------------------
    Canvas {
        id: lines
        anchors.fill: parent
        opacity: (1 - ls.storm) * (1 - ls.seg(ls.outro, 0, 0.4))
        onPaint: {
            let c = getContext("2d");
            c.reset();
            let n = Math.min(ls.count, 32);
            if (n < 2) return;
            c.strokeStyle = Qt.rgba(ls.acc.r, ls.acc.g, ls.acc.b, 0.55);
            c.lineWidth = ls.s(1.5);
            c.beginPath();
            let p = ls.starAt(0);
            c.moveTo(p.x, p.y);
            for (let i = 1; i < n; i++) { p = ls.starAt(i); c.lineTo(p.x, p.y); }
            c.stroke();
        }
    }
    Repeater {
        model: Math.min(ls.count, 32)
        delegate: Item {
            id: st
            required property int index
            readonly property point p: ls.starAt(st.index)
            x: st.p.x; y: st.p.y
            opacity: (1 - ls.storm) * (1 - ls.seg(ls.outro, 0, 0.4))
            Rectangle {
                width: ls.s(26); height: width; radius: width / 2
                x: -width / 2; y: -height / 2
                color: Qt.alpha(ls.acc, 0.25)
                scale: 0.6 + 0.4 * Math.abs(Math.sin(drift.t * 120 + st.index))
            }
            Rectangle {
                width: ls.s(8); height: width; radius: width / 2
                x: -width / 2; y: -height / 2
                color: "white"
                scale: 0
                Component.onCompleted: scale = 1
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 3 } }
            }
        }
    }

    MouseArea { anchors.fill: parent; enabled: !ls.unlocking; onPressed: (m) => { ls.restoreFocus(); sparks.burst(20, m.x, m.y); } }

    // ---- words ------------------------------------------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        opacity: ls.seg(ls.intro, 0.5, 1) * (1 - ls.seg(ls.outro, 0, 0.25))
        transform: Translate { x: ls.shake * ls.s(16) }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: ls.clockY + clockSrc.height + ls.s(6)
            text: ls.dateText.toUpperCase()
            font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(22); font.weight: Font.DemiBold; font.letterSpacing: ls.s(10)
            color: Qt.alpha(ThemeBackend.text, 0.8)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: ls.height * 0.68 + ls.s(70)
            text: ls.count === 0 && !ls.authenticating && !ls.statusBad ? "Draw your constellation: type your password" : ls.statusText
            font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(16); font.letterSpacing: ls.s(1)
            color: ls.statusBad ? ThemeBackend.red : Qt.alpha(ThemeBackend.text, 0.7)
        }
        Column {
            x: ls.s(56); y: ls.s(48)
            spacing: ls.s(4)
            Text { visible: ls.showGreeting; text: ls.greeting; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(20); font.weight: Font.DemiBold; color: ThemeBackend.text }
            Row {
                spacing: ls.s(8)
                visible: ls.showWeather && Weather.currentTempFormatted !== "--°" && Weather.currentTempFormatted !== ""
                Text { text: Weather.currentIcon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(18); color: ls.acc; anchors.verticalCenter: parent.verticalCenter }
                Text { text: Weather.currentTempFormatted; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(16); color: ThemeBackend.subtext0; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        LockKitMedia { kit: ls; fill: Qt.alpha("#05060a", 0.55); x: ls.s(48); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(40) }
        LockKitPower { kit: ls; fill: Qt.alpha("#05060a", 0.55); anchors.right: parent.right; anchors.rightMargin: ls.s(48); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(44) }
    }
}
