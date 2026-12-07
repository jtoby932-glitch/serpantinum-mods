import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import "../"

// lock-styles: "Shatter". The screen turns into a pane of frosted glass with the time etched into it.
//   locking   the desktop frosts over from the edges, a sheen slides across the glass
//   typing    every key strikes the glass below the clock: a crack races out from the impact point, and after
//             a few keys rings of fractures join them up like a spider's web. Backspace takes the last crack back
//   wrong     the cracks flare red, the pane judders, and the cracks heal back into the impact point
//   unlock    the pane bursts: some seventy shards fly out from the impact point, spinning and falling away
//             onto your desktop
LockKit {
    id: ls
    outroMs: 1600
    introMs: 1000

    readonly property color acc: ThemeBackend.mauve
    readonly property real diag: Math.sqrt(ls.width * ls.width + ls.height * ls.height)
    readonly property real px: ls.width / 2                 // impact point
    readonly property real py: ls.height * 0.64
    property int seed: Math.floor(Math.random() * 100000)

    function rnd(i) { let x = Math.sin((i + ls.seed) * 12.9898) * 43758.5453; return x - Math.floor(x); }

    // ---- cracks -----------------------------------------------------------------------------------------------------
    property int cracks: 0                   // how many are drawn (follows count, but heals on a wrong password)
    property real grow: 1                    // 0..1 growth of the newest crack
    property real heal: 0                    // 0..1 while healing
    property real flare: 0
    onKeyAdded: { ls.cracks = Math.min(ls.count, 24); ls.heal = 0; growAnim.restart(); }
    onKeyRemoved: { ls.cracks = Math.min(ls.count, 24); ls.grow = 1; }
    onCleared: if (ls.heal === 0) healAnim.restart()
    onWrong: { flareAnim.restart(); healAnim.restart(); }
    NumberAnimation { id: growAnim; target: ls; property: "grow"; from: 0; to: 1; duration: ls.dur(260); easing.type: Easing.OutQuad }
    SequentialAnimation {
        id: healAnim
        PauseAnimation { duration: ls.still ? 0 : 380 }
        NumberAnimation { target: ls; property: "heal"; from: 0; to: 1; duration: ls.dur(700); easing.type: Easing.InOutCubic }
        ScriptAction { script: { ls.cracks = Math.min(ls.count, 24); ls.heal = 0; } }
    }
    SequentialAnimation {
        id: flareAnim
        NumberAnimation { target: ls; property: "flare"; to: 1; duration: 90 }
        NumberAnimation { target: ls; property: "flare"; to: 0; duration: 900; easing.type: Easing.InQuad }
    }
    onCracksChanged: crackCanvas.requestPaint()
    onGrowChanged: crackCanvas.requestPaint()
    onHealChanged: crackCanvas.requestPaint()
    onFlareChanged: crackCanvas.requestPaint()

    // the path of crack i, as points from the impact point outwards
    function crackPath(i) {
        let a = i * 2.39996 + (ls.rnd(i * 7) - 0.5) * 0.6;
        let len = ls.diag * (0.18 + 0.42 * ls.rnd(i * 13 + 1));
        let n = 7 + Math.floor(ls.rnd(i * 3) * 5);
        let pts = [[ls.px, ls.py]], x = ls.px, y = ls.py;
        for (let k = 1; k <= n; k++) {
            a += (ls.rnd(i * 31 + k) - 0.5) * 0.7;
            let step = len / n * (0.6 + 0.8 * ls.rnd(i * 17 + k * 5));
            x += Math.cos(a) * step; y += Math.sin(a) * step;
            pts.push([x, y]);
        }
        return pts;
    }

    // ---- what is underneath -----------------------------------------------------------------------------------------
    Rectangle { anchors.fill: parent; color: ThemeBackend.crust }
    Image {
        anchors.fill: parent
        source: ls.desktopSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: ls.outro > 0
    }

    // ---- the pane (also the texture the shards are cut from) ----------------------------------------------------------
    Item {
        id: pane
        anchors.fill: parent
        transform: Translate { x: ls.shake * ls.s(14) }
        Image {
            id: wall
            anchors.fill: parent
            source: ls.wallpaperSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: false; cache: false
            sourceSize.width: Math.round(ls.width * 0.5)
            visible: false
            onStatusChanged: if (status === Image.Error) { let f = ls.wallpaperFallback(); if (String(source) !== f) source = f; }
        }
        MultiEffect {
            anchors.fill: parent
            source: wall
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            blur: ls.blurLevel === "off" ? 0.35 : ls.blurLevel === "light" ? 0.6 : 0.95
            saturation: -0.15
            brightness: -0.32
        }
        // frost: a pale wash, brighter at the edges
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(Qt.lighter(ls.acc, 1.4), 0.16) }
                GradientStop { position: 0.5; color: Qt.alpha(ThemeBackend.crust, 0.42) }
                GradientStop { position: 1; color: Qt.alpha(Qt.lighter(ls.acc, 1.4), 0.16) }
            }
        }
        // a sheen that slides across the glass every few seconds
        Rectangle {
            id: sheen
            width: ls.width * 0.22; height: ls.diag * 1.2
            y: -ls.height * 0.1
            rotation: 22
            opacity: 0.08
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: "white" }
                GradientStop { position: 1; color: "transparent" }
            }
            NumberAnimation on x { from: -ls.width * 0.5; to: ls.width * 1.3; duration: 7000; loops: Animation.Infinite; running: !ls.calm && ls.outro === 0; easing.type: Easing.InOutSine }
        }

        // the time, etched: a dark cut with a light edge under it
        Item {
            id: etch
            anchors.horizontalCenter: parent.horizontalCenter
            y: ls.height * 0.18
            width: clockTxt.implicitWidth; height: clockTxt.implicitHeight
            Text {
                x: -ls.s(2); y: -ls.s(3)
                text: clockTxt.text; font: clockTxt.font
                color: Qt.alpha("#000000", 0.45)
            }
            Text {
                x: ls.s(2); y: ls.s(2)
                text: clockTxt.text; font: clockTxt.font
                color: Qt.alpha("white", 0.35)
            }
            Text {
                id: clockTxt
                text: ls.hh + ":" + ls.mm
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(230); font.weight: Font.Black; font.letterSpacing: ls.s(-6)
                color: Qt.alpha(Qt.lighter(ls.acc, 1.5), 0.55)
            }
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: etch.y + etch.height + ls.s(4)
            spacing: ls.s(6)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ls.dateText.toUpperCase()
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(22); font.weight: Font.Bold; font.letterSpacing: ls.s(8)
                color: Qt.alpha(ThemeBackend.text, 0.75)
                style: Text.Raised; styleColor: Qt.alpha("#000000", 0.4)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: ls.showGreeting
                text: ls.greeting
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(16)
                color: Qt.alpha(ThemeBackend.text, 0.55)
            }
        }

        // the cracks
        Canvas {
            id: crackCanvas
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative
            onPaint: {
                let c = getContext("2d");
                c.reset();
                let n = ls.cracks;
                if (n <= 0) return;
                let keep = 1 - ls.heal;
                let red = ls.flare;
                let col = Qt.rgba(1, 1 - red * 0.7, 1 - red * 0.75, 0.85);
                c.lineCap = "round"; c.lineJoin = "round";
                let paths = [];
                for (let i = 0; i < n; i++) {
                    let pts = ls.crackPath(i);
                    let frac = (i === n - 1 ? ls.grow : 1) * keep;
                    paths.push({ pts: pts, frac: frac });
                    // glow then the hairline
                    for (let pass = 0; pass < 2; pass++) {
                        c.beginPath();
                        c.strokeStyle = pass === 0 ? Qt.rgba(ls.acc.r, ls.acc.g, ls.acc.b, 0.25 + red * 0.3) : col;
                        c.lineWidth = pass === 0 ? ls.s(5) : ls.s(1.3);
                        let total = pts.length - 1, upto = total * frac;
                        c.moveTo(pts[0][0], pts[0][1]);
                        for (let k = 1; k <= Math.ceil(upto); k++) {
                            let f = Math.min(1, upto - (k - 1));
                            let x = pts[k - 1][0] + (pts[k][0] - pts[k - 1][0]) * f;
                            let y = pts[k - 1][1] + (pts[k][1] - pts[k - 1][1]) * f;
                            c.lineTo(x, y);
                        }
                        c.stroke();
                    }
                }
                // after five strikes, rings join neighbouring cracks (a spider's web)
                if (n >= 5) {
                    let rings = Math.min(4, Math.floor((n - 3) / 2));
                    c.strokeStyle = Qt.rgba(1, 1 - red * 0.7, 1 - red * 0.75, 0.45 * keep);
                    c.lineWidth = ls.s(1);
                    let order = paths.map((p, i) => ({ i: i, a: Math.atan2(p.pts[2][1] - ls.py, p.pts[2][0] - ls.px) })).sort((u, v) => u.a - v.a);
                    for (let r = 1; r <= rings; r++) {
                        let k = Math.min(r * 2, 6);
                        c.beginPath();
                        for (let j = 0; j < order.length; j++) {
                            let p = paths[order[j].i].pts, q = paths[order[(j + 1) % order.length].i].pts;
                            if (k >= p.length || k >= q.length) continue;
                            c.moveTo(p[k][0], p[k][1]);
                            c.lineTo((p[k][0] + q[k][0]) / 2 + (ls.rnd(j * 9 + r) - 0.5) * ls.s(20), (p[k][1] + q[k][1]) / 2 + (ls.rnd(j * 5 + r) - 0.5) * ls.s(20));
                            c.lineTo(q[k][0], q[k][1]);
                        }
                        c.stroke();
                    }
                }
                // the impact point
                c.beginPath();
                c.fillStyle = Qt.rgba(1, 1, 1, 0.8 * keep);
                c.arc(ls.px, ls.py, ls.s(3 + Math.min(n, 8) * 0.6), 0, Math.PI * 2);
                c.fill();
            }
        }

        // where to strike, before any key
        Rectangle {
            width: ls.s(14); height: width; radius: width / 2
            x: ls.px - width / 2; y: ls.py - height / 2
            color: "transparent"
            border.width: ls.s(1.5); border.color: Qt.alpha("white", 0.6)
            visible: ls.cracks === 0
            SequentialAnimation on scale {
                running: ls.cracks === 0 && !ls.calm; loops: Animation.Infinite
                NumberAnimation { from: 1; to: 2.6; duration: 1600; easing.type: Easing.OutCubic }
                PauseAnimation { duration: 600 }
            }
            opacity: 2.2 - scale
        }
    }

    // the frozen desktop, frosting over as the lock comes in
    Image {
        anchors.fill: parent
        source: ls.freezePath
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: opacity > 0.01 && status === Image.Ready
        opacity: 1 - ls.outC(ls.intro)
        onStatusChanged: if (status === Image.Ready) ls.frozenReady()
    }

    MouseArea { anchors.fill: parent; enabled: !ls.unlocking; onPressed: ls.restoreFocus() }

    // ---- shards (only while unlocking) ------------------------------------------------------------------------------------
    ShaderEffectSource {
        id: paneTex
        sourceItem: pane
        hideSource: ls.outro > 0
        live: false
        recursive: false
        visible: false
        width: ls.width; height: ls.height
    }
    onUnlockingChanged: if (ls.unlocking) paneTex.scheduleUpdate()

    readonly property var shards: {
        let out = [];
        let sectors = 16, radii = [0, 0.05, 0.13, 0.25, 0.42, 0.68, 1.3];
        let angs = [];
        for (let i = 0; i < sectors; i++) angs.push((i + (ls.rnd(i * 41) - 0.5) * 0.6) / sectors * Math.PI * 2);
        for (let r = 0; r < radii.length - 1; r++) {
            for (let i = 0; i < sectors; i++) {
                let a0 = angs[i] + (ls.rnd(r * 7 + i) - 0.5) * 0.08, a1 = angs[(i + 1) % sectors] + (i === sectors - 1 ? Math.PI * 2 : 0);
                let j0 = 1 + (ls.rnd(r * 13 + i * 3) - 0.5) * 0.25, j1 = 1 + (ls.rnd(r * 13 + i * 3 + 1) - 0.5) * 0.25;
                let r0 = radii[r] * ls.diag, r1 = radii[r + 1] * ls.diag;
                let pts = r === 0
                    ? [[ls.px, ls.py], [ls.px + Math.cos(a0) * r1 * j0, ls.py + Math.sin(a0) * r1 * j0], [ls.px + Math.cos(a1) * r1 * j1, ls.py + Math.sin(a1) * r1 * j1]]
                    : [[ls.px + Math.cos(a0) * r0 * j1, ls.py + Math.sin(a0) * r0 * j1], [ls.px + Math.cos(a0) * r1 * j0, ls.py + Math.sin(a0) * r1 * j0],
                       [ls.px + Math.cos(a1) * r1 * j1, ls.py + Math.sin(a1) * r1 * j1], [ls.px + Math.cos(a1) * r0 * j0, ls.py + Math.sin(a1) * r0 * j0]];
                let cxs = 0, cys = 0;
                for (let p of pts) { cxs += p[0]; cys += p[1]; }
                cxs /= pts.length; cys /= pts.length;
                let am = (a0 + a1) / 2;
                out.push({ pts: pts, cx: cxs, cy: cys, dx: Math.cos(am), dy: Math.sin(am), ring: r,
                           spin: (ls.rnd(r * 101 + i) - 0.5) * 540, delay: r * 0.045 + ls.rnd(i * 77 + r) * 0.05,
                           speed: (1.4 - r * 0.16) * (0.7 + 0.6 * ls.rnd(i * 53 + r)) });
            }
        }
        return out;
    }
    Repeater {
        model: ls.unlocking ? ls.shards : []
        delegate: Shape {
            id: shard
            required property var modelData
            readonly property real t: ls.seg(ls.outro, shard.modelData.delay, 1)
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: 1 - ls.seg(shard.t, 0.6, 1)
            transform: [
                Rotation { origin.x: shard.modelData.cx; origin.y: shard.modelData.cy; angle: shard.modelData.spin * shard.t },
                Scale { origin.x: shard.modelData.cx; origin.y: shard.modelData.cy; xScale: 1 + 0.35 * shard.t * (1 - shard.modelData.ring / 6); yScale: xScale },
                Translate {
                    x: shard.modelData.dx * shard.modelData.speed * ls.diag * 0.35 * shard.t
                    y: shard.modelData.dy * shard.modelData.speed * ls.diag * 0.25 * shard.t + ls.height * 1.1 * shard.t * shard.t
                }
            ]
            ShapePath {
                strokeWidth: ls.s(1)
                strokeColor: Qt.alpha("white", 0.5)
                fillItem: paneTex
                startX: shard.modelData.pts[0][0]; startY: shard.modelData.pts[0][1]
                PathPolyline { path: shard.modelData.pts.concat([shard.modelData.pts[0]]).map(p => Qt.point(p[0], p[1])) }
            }
        }
    }
    // the flash of the break
    Rectangle {
        width: ls.diag * 0.5 * ls.outC(ls.seg(ls.outro, 0, 0.25)); height: width; radius: width / 2
        x: ls.px - width / 2; y: ls.py - height / 2
        visible: ls.unlocking
        color: "white"
        opacity: 0.55 * (1 - ls.seg(ls.outro, 0.05, 0.3))
    }

    // ---- words and controls ---------------------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        opacity: ls.seg(ls.intro, 0.4, 1) * (1 - ls.seg(ls.outro, 0, 0.15))
        transform: Translate { x: ls.shake * ls.s(22) }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: ls.py + ls.s(40)
            text: ls.statusText
            font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(17); font.weight: Font.DemiBold; font.letterSpacing: ls.s(1)
            color: ls.statusBad ? ThemeBackend.red : Qt.alpha(ThemeBackend.text, 0.85)
            style: Text.Raised; styleColor: Qt.alpha("#000000", 0.35)
        }
        Row {
            x: ls.s(56); y: ls.s(48)
            spacing: ls.s(10)
            visible: ls.showWeather && Weather.currentTempFormatted !== "--°" && Weather.currentTempFormatted !== ""
            Text { text: Weather.currentIcon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(24); color: ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
            Text { text: Weather.currentTempFormatted; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(22); font.weight: Font.Bold; color: ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
        }
        LockKitMedia { kit: ls; fill: Qt.alpha("white", 0.12); x: ls.s(48); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(40) }
        LockKitPower { kit: ls; fill: Qt.alpha("white", 0.12); anchors.right: parent.right; anchors.rightMargin: ls.s(48); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(44) }
    }
}
