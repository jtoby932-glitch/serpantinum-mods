import QtQuick
import QtQuick.Effects
import Quickshell
import "../"

// lock-styles: "Tide". Your wallpaper and a big clock lie under a sheet of moving water (shaders/tide.frag).
//   locking   water floods up from the bottom of the screen over your desktop
//   typing    every key drops into the water: rings spread from where it lands and bend the clock, and a
//             bubble rises from it
//   music     while something plays, the swell rises and falls a little more
//   wrong     the water churns, then settles
//   unlock    the water drains down off the screen, uncovering your desktop
LockKit {
    id: ls
    outroMs: 1300
    introMs: 1300

    readonly property color acc: ThemeBackend.mauve
    property real time: 0
    NumberAnimation on time { from: 0; to: 100000; duration: 100000000; loops: Animation.Infinite; running: !ls.still }
    property real churn: 0
    readonly property real level: ls.unlocking ? ls.inOut(ls.outro) : 1 - ls.outC(ls.intro)

    // drops: x, y, start time, strength
    property var drops: [Qt.vector4d(0, 0, 0, 0), Qt.vector4d(0, 0, 0, 0), Qt.vector4d(0, 0, 0, 0), Qt.vector4d(0, 0, 0, 0),
                         Qt.vector4d(0, 0, 0, 0), Qt.vector4d(0, 0, 0, 0), Qt.vector4d(0, 0, 0, 0), Qt.vector4d(0, 0, 0, 0)]
    property int dropNext: 0
    function addDrop(x, y, strength) {
        let d = ls.drops.slice();
        d[ls.dropNext] = Qt.vector4d(x, y, ls.time, strength);
        ls.dropNext = (ls.dropNext + 1) % 8;
        ls.drops = d;
    }
    onKeyAdded: {
        let x = 0.3 + Math.random() * 0.4, y = 0.58 + Math.random() * 0.18;
        ls.addDrop(x, y, 1.0);
        bubbles.model.append({ bx: x, by: y, born: Date.now() });
        if (bubbles.model.count > 24) bubbles.model.remove(0);
    }
    onKeyRemoved: ls.addDrop(0.5, 0.67, 0.4)
    onWrong: { churnAnim.restart(); ls.addDrop(0.5, 0.5, 1.6); }
    SequentialAnimation {
        id: churnAnim
        NumberAnimation { target: ls; property: "churn"; to: 1; duration: 120 }
        NumberAnimation { target: ls; property: "churn"; to: 0; duration: 1400; easing.type: Easing.OutCubic }
    }
    // a slow pulse while music plays: a drop in the middle every couple of seconds
    Timer {
        interval: 2200; repeat: true
        running: ls.showMedia && MprisController.isPlaying && !ls.unlocking && !ls.calm
        onTriggered: ls.addDrop(0.5 + (Math.random() - 0.5) * 0.5, 0.45 + Math.random() * 0.3, 0.35)
    }
    // the odd raindrop at rest
    Timer {
        interval: 3800; repeat: true
        running: !ls.active && !ls.unlocking && !ls.calm
        onTriggered: ls.addDrop(Math.random(), 0.2 + Math.random() * 0.7, 0.5)
    }

    Rectangle { anchors.fill: parent; color: ThemeBackend.crust }

    // ---- what the water covers (the scene) --------------------------------------------------------------------------
    Item {
        id: sceneItem
        anchors.fill: parent
        visible: false
        Image {
            id: wall
            anchors.fill: parent
            source: ls.wallpaperSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: false; cache: false
            sourceSize.width: Math.round(ls.width * 0.6)
            visible: false
            onStatusChanged: if (status === Image.Error) { let f = ls.wallpaperFallback(); if (String(source) !== f) source = f; }
        }
        MultiEffect {
            anchors.fill: parent
            source: wall
            autoPaddingEnabled: false
            blurEnabled: ls.blurLevel !== "off"
            blurMax: 64
            blur: ls.blurLevel === "strong" ? 1.0 : 0.55
            saturation: 0.1
            brightness: -0.3
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(ThemeBackend.crust, 0.35) }
                GradientStop { position: 1; color: Qt.alpha(Qt.darker(ls.acc, 3), 0.7) }
            }
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: ls.height * 0.2
            spacing: ls.s(-10)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ls.hh + ":" + ls.mm
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(250); font.weight: Font.Light; font.letterSpacing: ls.s(-4)
                color: Qt.alpha(ThemeBackend.text, 0.92)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ls.dateText
                font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(28); font.weight: Font.Medium
                color: Qt.lighter(ls.acc, 1.3)
            }
        }
    }
    ShaderEffectSource { id: sceneTex; sourceItem: sceneItem; hideSource: true; live: true; visible: false }

    // what is above the water: the frozen desktop when locking, your desktop when unlocking
    Image {
        id: deskImg
        anchors.fill: parent
        source: ls.unlocking ? ls.desktopSource : (ls.freezePath !== "" ? ls.freezePath : ls.wallpaperSource)
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: false
        onStatusChanged: if (status === Image.Ready && ls.freezePath !== "" && !ls.unlocking) ls.frozenReady()
    }

    ShaderEffect {
        anchors.fill: parent
        property var scene: sceneTex
        property var desk: deskImg
        property real time: ls.time
        property real level: ls.level
        property real churn: ls.churn
        property real aspect: ls.width / Math.max(1, ls.height)
        property real calm: ls.calm ? 1 : 0
        property color tint: ls.acc
        property vector4d d0: ls.drops[0]
        property vector4d d1: ls.drops[1]
        property vector4d d2: ls.drops[2]
        property vector4d d3: ls.drops[3]
        property vector4d d4: ls.drops[4]
        property vector4d d5: ls.drops[5]
        property vector4d d6: ls.drops[6]
        property vector4d d7: ls.drops[7]
        fragmentShader: Qt.resolvedUrl("shaders/tide.frag.qsb")
    }

    // bubbles rising from where keys landed (above the water, so they stay round)
    Repeater {
        id: bubbles
        model: ListModel {}
        delegate: Rectangle {
            id: bub
            required property real bx
            required property real by
            required property int index
            property real t: 0
            width: ls.s(8 + (bub.index % 3) * 4); height: width; radius: width / 2
            x: bub.bx * ls.width + Math.sin(bub.t * 12 + bub.index) * ls.s(10) - width / 2
            y: bub.by * ls.height - bub.t * ls.height * 0.35
            color: "transparent"
            border.width: ls.s(1.5); border.color: Qt.alpha("white", 0.7)
            opacity: (1 - bub.t) * (1 - ls.outro)
            NumberAnimation on t { from: 0; to: 1; duration: 2600; easing.type: Easing.OutQuad }
        }
    }

    MouseArea { anchors.fill: parent; enabled: !ls.unlocking; onPressed: (m) => { ls.restoreFocus(); ls.addDrop(m.x / ls.width, m.y / ls.height, 0.7); } }

    // ---- above the water --------------------------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        opacity: ls.seg(ls.intro, 0.5, 1) * (1 - ls.seg(ls.outro, 0, 0.25))
        transform: Translate { x: ls.shake * ls.s(16) }
        // typed: a row of droplets
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: ls.height * 0.66
            spacing: ls.s(10)
            Repeater {
                model: Math.min(ls.count, 24)
                delegate: Rectangle {
                    width: ls.s(12); height: ls.s(16); radius: ls.s(6)
                    color: Qt.alpha(Qt.lighter(ls.acc, 1.4), 0.9)
                    scale: 0
                    Component.onCompleted: scale = 1
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: ls.height * 0.66 + ls.s(40)
            text: ls.statusText
            font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(17); font.weight: Font.DemiBold; font.letterSpacing: ls.s(1)
            color: ls.statusBad ? ThemeBackend.red : Qt.alpha(ThemeBackend.text, 0.85)
            style: Text.Raised; styleColor: Qt.alpha("#000000", 0.35)
        }
        Column {
            x: ls.s(56); y: ls.s(48)
            spacing: ls.s(4)
            Text { visible: ls.showGreeting; text: ls.greeting; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(20); font.weight: Font.DemiBold; color: ThemeBackend.text }
            Row {
                spacing: ls.s(8)
                visible: ls.showWeather && Weather.currentTempFormatted !== "--°" && Weather.currentTempFormatted !== ""
                Text { text: Weather.currentIcon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(18); color: Qt.lighter(ls.acc, 1.3); anchors.verticalCenter: parent.verticalCenter }
                Text { text: Weather.currentTempFormatted; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(16); color: ThemeBackend.subtext0; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        LockKitMedia { kit: ls; fill: Qt.alpha(ThemeBackend.crust, 0.45); x: ls.s(48); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(40) }
        LockKitPower { kit: ls; fill: Qt.alpha(ThemeBackend.crust, 0.45); anchors.right: parent.right; anchors.rightMargin: ls.s(48); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(44) }
    }
}
