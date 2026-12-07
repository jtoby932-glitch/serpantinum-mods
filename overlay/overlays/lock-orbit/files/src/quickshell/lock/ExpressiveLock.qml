import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import "../"

// lock-styles: "Expressive" (in the spirit of DarkShadow's Glance, Material 3 Expressive).
//   left      a huge clock: the hours in your accent over the minutes. Each digit rolls like a slot machine when
//             it changes. A soft blob in your accent breathes and turns behind it
//   right     cards that rise in one after another: you, the music (its cover pulses while it plays), the week
//   bottom    the password pill: every key pops in a shape (circle, diamond, triangle, squircle, star…) that
//             spins into place
//   wrong     the shapes drop out of the pill and fall off the screen, the pill wobbles
//   unlock    the pill swells into a circle of accent, the clock flies left, the cards right
LockKit {
    id: ls
    outroMs: 1100
    introMs: 1200

    readonly property color acc: ThemeBackend.mauve
    readonly property color onAcc: ThemeBackend.crust
    readonly property real k: Math.max(0.7, Math.min(1.25, ls.height / 1200))
    readonly property bool wide: ls.width > ls.height * 1.2
    function stg(i) { return ls.outC(ls.seg(ls.intro, i * 0.12, 0.5 + i * 0.12)); }
    readonly property real away: ls.inOut(ls.seg(ls.outro, 0.1, 0.8))

    property real phase: 0
    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 14000; loops: Animation.Infinite; running: !ls.calm }

    // ---- background -------------------------------------------------------------------------------------------------
    Rectangle { anchors.fill: parent; color: ThemeBackend.crust }
    Image {
        anchors.fill: parent
        source: ls.desktopSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: ls.outro > 0.3
    }
    Item {
        anchors.fill: parent
        opacity: 1 - ls.seg(ls.outro, 0.45, 1)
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
            blurEnabled: ls.blurLevel !== "off"
            blurMax: 64
            blur: ls.blurLevel === "strong" ? 0.95 : 0.5
            saturation: 0.2
            brightness: -0.42
            scale: 1.06 - 0.06 * ls.intro + 0.05 * ls.outro
        }
        Rectangle { anchors.fill: parent; color: Qt.alpha(ThemeBackend.crust, 0.42) }
    }
    Image {
        anchors.fill: parent
        source: ls.freezePath
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: opacity > 0.01 && status === Image.Ready
        opacity: 1 - Math.min(1, ls.intro * 2)
        onStatusChanged: if (status === Image.Ready) ls.frozenReady()
    }
    MouseArea { anchors.fill: parent; enabled: !ls.unlocking; onPressed: ls.restoreFocus() }

    // ---- a rolling digit ------------------------------------------------------------------------------------------------
    component Roll: Item {
        id: roll
        property string text: ""
        property color color: ThemeBackend.text
        property real px: ls.s(200)
        property string shown: ""
        property string old: ""
        property real t: 1
        width: tm.advanceWidth; height: metric.height * 0.86
        clip: true
        FontMetrics { id: metric; font.family: ThemeBackend.fontFamily; font.pixelSize: roll.px; font.weight: Font.Black }
        TextMetrics { id: tm; font: metric.font; text: "0" }
        onTextChanged: {
            if (roll.shown === roll.text) return;
            roll.old = roll.shown; roll.shown = roll.text;
            if (ls.still) { roll.t = 1; return; }
            rollAnim.restart();
        }
        Component.onCompleted: { roll.shown = roll.text; roll.t = 1; }
        NumberAnimation { id: rollAnim; target: roll; property: "t"; from: 0; to: 1; duration: 620; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
        Text {
            text: roll.old; color: roll.color; font: metric.font
            y: -roll.t * roll.height - height * 0.07
            opacity: 1 - roll.t
        }
        Text {
            text: roll.shown; color: roll.color; font: metric.font
            y: (1 - roll.t) * roll.height - height * 0.07
        }
    }

    // ---- the clock -----------------------------------------------------------------------------------------------------
    Item {
        id: left
        readonly property real px: ls.s(250) * ls.k
        width: clockCol.width; height: clockCol.height
        x: ls.wide ? ls.width * 0.09 : (ls.width - width) / 2
        y: (ls.height - height) / 2 - ls.height * 0.06
        opacity: ls.stg(0) * (1 - ls.seg(ls.outro, 0.3, 0.8))
        transform: Translate { x: -(1 - ls.stg(0)) * ls.s(120) - ls.away * ls.width * 0.6 }

        // the blob
        Shape {
            id: blob
            readonly property real r: left.px * 1.15
            width: r * 2.4; height: width
            x: clockCol.width * 0.35 - width / 2; y: clockCol.height / 2 - height / 2
            rotation: ls.phase * 57.3 * 0.5
            opacity: 0.16
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: ls.acc
                PathPolyline {
                    path: {
                        let pts = [], n = 64, cx = blob.width / 2, cy = blob.height / 2;
                        for (let i = 0; i <= n; i++) {
                            let a = i / n * Math.PI * 2;
                            let r = blob.r * (1 + 0.09 * Math.sin(a * 3 + ls.phase * 2) + 0.06 * Math.sin(a * 5 - ls.phase * 3) + 0.04 * Math.sin(a * 2 + ls.phase));
                            pts.push(Qt.point(cx + Math.cos(a) * r, cy + Math.sin(a) * r));
                        }
                        return pts;
                    }
                }
            }
        }
        Column {
            id: clockCol
            spacing: -left.px * 0.16
            Text {
                text: ls.dateText
                color: ThemeBackend.text
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(28) * ls.k; font.weight: Font.DemiBold
                bottomPadding: left.px * 0.2
            }
            Row {
                Roll { text: ls.hh.charAt(0); color: ls.acc; px: left.px }
                Roll { text: ls.hh.charAt(1); color: ls.acc; px: left.px }
            }
            Row {
                Roll { text: ls.mm.charAt(0); color: ThemeBackend.text; px: left.px }
                Roll { text: ls.mm.charAt(1); color: ThemeBackend.text; px: left.px }
            }
        }
    }

    // ---- the cards -------------------------------------------------------------------------------------------------------
    component Card: Rectangle {
        id: card
        property int idx: 0
        radius: ls.s(32)
        color: Qt.alpha(ThemeBackend.surface0, 0.72)
        border.width: ls.s(1); border.color: Qt.alpha(ThemeBackend.text, 0.06)
        opacity: ls.stg(1 + card.idx) * (1 - ls.seg(ls.outro, 0.2 + card.idx * 0.08, 0.7 + card.idx * 0.08))
        transform: [
            Translate { y: (1 - ls.stg(1 + card.idx)) * ls.s(80); x: ls.inOut(ls.seg(ls.outro, 0.1 + card.idx * 0.08, 0.75 + card.idx * 0.08)) * ls.width * 0.5 },
            Rotation { origin.x: card.width / 2; origin.y: card.height; angle: (1 - ls.stg(1 + card.idx)) * 8 }
        ]
    }
    Column {
        id: cards
        width: Math.min(ls.s(460) * ls.k, ls.width * 0.34)
        x: ls.wide ? ls.width * 0.91 - width : (ls.width - width) / 2
        y: (ls.height - height) / 2 - ls.height * 0.06
        visible: ls.wide
        spacing: ls.s(16)

        // you
        Card {
            idx: 0
            width: parent.width; height: ls.s(110)
            Rectangle {
                id: av
                x: ls.s(20); anchors.verticalCenter: parent.verticalCenter
                width: ls.s(70); height: width; radius: ls.s(24)
                color: ls.acc
                clip: true
                rotation: Math.sin(ls.phase) * 6
                Image { id: avImg; anchors.fill: parent; source: ls.avatarSource; fillMode: Image.PreserveAspectCrop; visible: false; asynchronous: true; sourceSize.width: ls.s(140) }
                Rectangle { id: avMask; anchors.fill: parent; radius: parent.radius; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: parent; source: avImg; maskEnabled: true; maskSource: avMask; visible: avImg.status === Image.Ready }
                Text { anchors.centerIn: parent; visible: avImg.status !== Image.Ready; text: String(SystemInfo.username || "?").charAt(0).toUpperCase(); font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(30); font.weight: Font.Black; color: ls.onAcc }
            }
            Column {
                anchors.left: av.right; anchors.leftMargin: ls.s(18); anchors.right: parent.right; anchors.rightMargin: ls.s(18)
                anchors.verticalCenter: parent.verticalCenter
                spacing: ls.s(4)
                Text { width: parent.width; elide: Text.ElideRight; text: ls.showGreeting ? ls.greeting : String(SystemInfo.username || ""); font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(20); font.weight: Font.Bold; color: ThemeBackend.text }
                Row {
                    spacing: ls.s(8)
                    visible: ls.showWeather && Weather.currentTempFormatted !== "--°" && Weather.currentTempFormatted !== ""
                    Text { text: Weather.currentIcon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(17); color: ls.acc; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: Weather.currentTempFormatted; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(15); color: ThemeBackend.subtext0; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
        // the music
        Card {
            idx: 1
            visible: ls.showMedia && MprisController.activePlayer !== null && MprisController.trackTitle !== ""
            width: parent.width; height: ls.s(150)
            clip: true
            Rectangle {
                anchors.fill: parent; radius: parent.radius
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(ls.acc, 0.35) }
                    GradientStop { position: 0.65; color: "transparent" } }
            }
            Rectangle {
                id: ring
                width: cover.width + ls.s(18); height: width; radius: width / 2
                x: cover.x - ls.s(9); y: cover.y - ls.s(9)
                color: "transparent"; border.width: ls.s(3); border.color: ls.acc
                scale: MprisController.isPlaying && !ls.calm ? 1 + 0.06 * Math.abs(Math.sin(ls.phase * 9)) : 1
                opacity: MprisController.isPlaying ? 0.8 : 0.3
            }
            Rectangle {
                id: cover
                x: ls.s(26); anchors.verticalCenter: parent.verticalCenter
                width: ls.s(96); height: width; radius: width / 2
                color: Qt.alpha(ls.acc, 0.3)
                rotation: MprisController.isPlaying && !ls.calm ? ls.phase * 57.3 * 2 : 0
                Image { id: cv; anchors.fill: parent; source: MprisController.currentArtUrl || ""; fillMode: Image.PreserveAspectCrop; visible: false; asynchronous: true; sourceSize.width: ls.s(200) }
                Rectangle { id: cvMask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: parent; source: cv; maskEnabled: true; maskSource: cvMask; visible: cv.status === Image.Ready }
            }
            Column {
                anchors.left: cover.right; anchors.leftMargin: ls.s(26); anchors.right: parent.right; anchors.rightMargin: ls.s(20)
                anchors.verticalCenter: parent.verticalCenter
                spacing: ls.s(4)
                Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackTitle; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(19); font.weight: Font.Bold; color: ThemeBackend.text }
                Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackArtist; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(14); color: ThemeBackend.subtext0 }
                Row {
                    topPadding: ls.s(8)
                    spacing: ls.s(8)
                    Repeater {
                        model: [{ a: "prev", i: "󰒮" }, { a: "play", i: MprisController.isPlaying ? "󰏤" : "󰐊" }, { a: "next", i: "󰒭" }]
                        delegate: Rectangle {
                            id: mb
                            required property var modelData
                            width: mb.modelData.a === "play" ? ls.s(64) : ls.s(42); height: ls.s(42)
                            radius: mb.modelData.a === "play" && MprisController.isPlaying ? ls.s(14) : height / 2
                            Behavior on radius { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                            color: mb.modelData.a === "play" ? ls.acc : (mbm.containsMouse ? Qt.alpha(ThemeBackend.text, 0.14) : Qt.alpha(ThemeBackend.text, 0.07))
                            Text { anchors.centerIn: parent; text: mb.modelData.i; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(18); color: mb.modelData.a === "play" ? ls.onAcc : ThemeBackend.text }
                            MouseArea {
                                id: mbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { ls.restoreFocus(); let p = MprisController.activePlayer; if (!p) return;
                                    if (mb.modelData.a === "play") p.togglePlaying(); else if (mb.modelData.a === "next") p.next(); else p.previous(); }
                            }
                        }
                    }
                }
            }
        }
        // the week
        Card {
            idx: 2
            width: parent.width; height: ls.s(96)
            Row {
                anchors.centerIn: parent
                spacing: ls.s(8)
                Repeater {
                    model: 7
                    delegate: Rectangle {
                        id: day
                        required property int index
                        readonly property var d: { let x = new Date(ls.now); let dow = (x.getDay() + 6) % 7; x.setDate(x.getDate() - dow + day.index); return x; }
                        readonly property bool today: day.d.getDate() === ls.now.getDate()
                        width: (cards.width - ls.s(48) - ls.s(48)) / 7; height: ls.s(64)
                        radius: day.today ? ls.s(18) : width / 2
                        color: day.today ? ls.acc : "transparent"
                        Column {
                            anchors.centerIn: parent
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(day.d, "ddd").charAt(0); font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(12); font.weight: Font.Bold; color: day.today ? ls.onAcc : ThemeBackend.subtext0 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: day.d.getDate(); font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(19); font.weight: Font.Black; color: day.today ? ls.onAcc : ThemeBackend.text }
                        }
                    }
                }
            }
        }
    }

    // ---- the password pill ------------------------------------------------------------------------------------------------
    // a key's shape: 0 circle, 1 diamond, 2 triangle, 3 squircle, 4 star, 5 hexagon
    component KeyShape: Shape {
        id: ks
        property int kind: 0
        property real sz: ls.s(22)
        property color fill: ls.acc
        width: sz; height: sz
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: ks.fill
            PathPolyline {
                path: {
                    let pts = [], c = ks.sz / 2, r = ks.sz / 2;
                    let n = [40, 4, 3, 40, 10, 6][ks.kind % 6];
                    for (let i = 0; i <= n; i++) {
                        let a = i / n * Math.PI * 2 - Math.PI / 2;
                        let rr = r;
                        if (ks.kind % 6 === 4) rr = i % 2 === 0 ? r : r * 0.48;
                        if (ks.kind % 6 === 3) { let q = Math.pow(Math.abs(Math.cos(a)), 0.5) * Math.sign(Math.cos(a)), w = Math.pow(Math.abs(Math.sin(a)), 0.5) * Math.sign(Math.sin(a)); pts.push(Qt.point(c + q * r * 0.92, c + w * r * 0.92)); continue; }
                        pts.push(Qt.point(c + Math.cos(a) * rr, c + Math.sin(a) * rr));
                    }
                    return pts;
                }
            }
        }
    }
    property var fallers: []          // shapes dropping out after a wrong password
    onWrong: { let f = []; for (let i = 0; i < Math.min(lastCount, 18); i++) f.push(i); ls.fallers = f; fallT.restart(); }
    property int lastCount: 0
    onCountChanged: if (ls.count > 0) ls.lastCount = ls.count
    property real fall: 0
    NumberAnimation { id: fallT; target: ls; property: "fall"; from: 0; to: 1; duration: ls.dur(1100); easing.type: Easing.InQuad; onFinished: ls.fallers = [] }

    Rectangle {
        id: pill
        property real baseW: Math.max(ls.s(320), Math.min(ls.width * 0.5, ls.s(60) + Math.min(ls.count, 18) * ls.s(32)))
        width: baseW + ls.away * ls.diag
        height: ls.s(72) + ls.away * ls.diag
        radius: height / 2
        Behavior on baseW { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
        x: (ls.width - width) / 2 + ls.shake * ls.s(26)
        y: ls.height * 0.83 - height / 2
        color: ls.unlocking ? ls.acc : Qt.alpha(ThemeBackend.surface0, 0.8)
        border.width: ls.s(2); border.color: ls.statusBad ? ThemeBackend.red : Qt.alpha(ls.acc, ls.active ? 0.9 : 0.35)
        opacity: ls.stg(3) * (1 - ls.seg(ls.outro, 0.7, 1))
        scale: 0.8 + 0.2 * ls.stg(3)
        Row {
            anchors.centerIn: parent
            spacing: ls.s(10)
            visible: !ls.unlocking
            Repeater {
                model: Math.min(ls.count, 18)
                delegate: KeyShape {
                    required property int index
                    kind: index * 7 % 6
                    rotation: -180
                    scale: 0
                    Component.onCompleted: { rotation = 0; scale = 1; }
                    Behavior on rotation { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: ls.count === 0 && !ls.unlocking
            text: ls.authenticating ? "Checking…" : ls.lockedOut || ls.failed ? ls.statusText : "Enter password"
            font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(17); font.weight: Font.DemiBold
            color: ls.statusBad ? ThemeBackend.red : ThemeBackend.subtext0
        }
    }
    readonly property real diag: Math.sqrt(ls.width * ls.width + ls.height * ls.height)
    // the fallers
    Repeater {
        model: ls.fallers
        delegate: KeyShape {
            required property int index
            kind: index * 7 % 6
            fill: ThemeBackend.red
            x: ls.width / 2 - (ls.lastCount * ls.s(32)) / 2 + index * ls.s(32) + (index % 3 - 1) * ls.fall * ls.s(120)
            y: ls.height * 0.83 - sz / 2 + ls.fall * ls.fall * ls.height * 0.4 - Math.sin(ls.fall * Math.PI) * ls.s(60)
            rotation: ls.fall * (index % 2 ? 400 : -300)
            opacity: 1 - ls.fall
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: pill.y + pill.height + ls.s(14)
        visible: ls.count > 0 && !ls.unlocking
        text: ls.statusText
        font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(14)
        color: ls.statusBad ? ThemeBackend.red : ThemeBackend.subtext0
    }

    LockKitPower {
        kit: ls
        fill: Qt.alpha(ThemeBackend.surface0, 0.72)
        anchors.right: parent.right; anchors.rightMargin: ls.s(48)
        y: ls.height * 0.83 - height / 2
        opacity: ls.stg(4) * (1 - ls.seg(ls.outro, 0, 0.3))
    }
}
