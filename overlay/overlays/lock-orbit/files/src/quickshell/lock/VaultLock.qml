import QtQuick
import QtQuick.Effects
import Quickshell
import "../"

// lock-styles: "Vault". A safe door in your accent fills the middle of the screen.
//   time      the outer ring is the minutes, the inner ring the hours; both turn so that now sits under the
//             notch at the top. A light runs round the rim once a minute. The handle shows HH:MM.
//   locking   the door swings in from the side and twelve bolts shoot out round its edge
//   typing    every key turns the combination ring a notch (alternating directions, like a real safe) and
//             lights the next bolt
//   wrong     the ring spins back to zero, the bolts flash red and the door judders
//   unlock    the bolts pull back one by one, the handle spins, and the door splits down the middle and
//             swings open onto your desktop
LockKit {
    id: ls
    outroMs: 1500
    introMs: 1100

    readonly property color acc: ThemeBackend.mauve
    readonly property color bad: ThemeBackend.red
    readonly property real dd: Math.min(ls.height * 0.68, ls.width * 0.46)      // door diameter
    readonly property real cx: ls.width / 2
    readonly property real cy: ls.height * 0.47

    // timelines
    readonly property real tSwing: ls.outC(ls.seg(ls.intro, 0, 0.8))
    readonly property real tBolts: ls.outC(ls.seg(ls.intro, 0.55, 1)) * (1 - ls.seg(ls.outro, 0, 0.32))
    readonly property real tSpin: ls.inOut(ls.seg(ls.outro, 0.15, 0.5))
    readonly property real tOpen: ls.inC(ls.seg(ls.outro, 0.45, 1))

    // the combination ring
    property real comb: 0
    Behavior on comb { SpringAnimation { spring: 3.2; damping: 0.28; epsilon: 0.05 } }
    onKeyAdded: ls.comb += (ls.count % 2 === 1 ? 36 : -24)
    onKeyRemoved: ls.comb -= 12
    onCleared: ls.comb = 0
    property real flash: 0
    onWrong: { ls.comb = 0; flashAnim.restart(); }
    SequentialAnimation {
        id: flashAnim
        NumberAnimation { target: ls; property: "flash"; to: 1; duration: 80 }
        PauseAnimation { duration: 500 }
        NumberAnimation { target: ls; property: "flash"; to: 0; duration: 500 }
    }

    // ---- what is underneath (shown while the door opens) -------------------------------------------------------
    Rectangle { anchors.fill: parent; color: ThemeBackend.crust }
    Image {
        anchors.fill: parent
        source: ls.desktopSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: ls.outro > 0
        scale: 1.04 - 0.04 * ls.tOpen
    }

    // ---- background -----------------------------------------------------------------------------------------------
    Item {
        id: bg
        anchors.fill: parent
        opacity: 1 - ls.seg(ls.outro, 0.5, 0.95)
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
            blur: ls.blurLevel === "strong" ? 0.9 : 0.5
            saturation: -0.35
            brightness: -0.38
        }
        // a pool of accent light behind the door, darker corners
        Rectangle {
            width: ls.dd * 2.2; height: width; radius: width / 2
            x: ls.cx - width / 2; y: ls.cy - height / 2
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0; color: Qt.alpha(ls.acc, 0.0) }
                GradientStop { position: 0.5; color: Qt.alpha(ls.acc, 0.10) }
                GradientStop { position: 1; color: Qt.alpha(ls.acc, 0.0) }
            }
            opacity: 0.8
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(ThemeBackend.crust, 0.55) }
                GradientStop { position: 0.5; color: Qt.alpha(ThemeBackend.crust, 0.25) }
                GradientStop { position: 1; color: Qt.alpha(ThemeBackend.crust, 0.7) }
            }
        }
    }

    // the frozen desktop, dissolving as the lock comes in
    Image {
        anchors.fill: parent
        source: ls.freezePath
        fillMode: Image.PreserveAspectCrop
        asynchronous: false; cache: false
        visible: opacity > 0.01 && status === Image.Ready
        opacity: 1 - Math.min(1, ls.intro * 1.8)
        onStatusChanged: if (status === Image.Ready) ls.frozenReady()
    }

    MouseArea { anchors.fill: parent; enabled: !ls.unlocking; onPressed: ls.restoreFocus() }

    // ---- the door ----------------------------------------------------------------------------------------------------------
    Item {
        id: door
        anchors.fill: parent
        opacity: ls.tSwing
        transform: [
            Scale { origin.x: ls.cx; origin.y: ls.cy; xScale: 0.55 + 0.45 * ls.tSwing; yScale: 0.55 + 0.45 * ls.tSwing },
            Rotation { origin.x: ls.cx; origin.y: ls.cy; angle: -110 * (1 - ls.tSwing) },
            Translate { x: ls.shake * ls.s(18) }
        ]

        // bolts round the edge (drawn first: they slide out from under the door)
        Repeater {
            model: 12
            delegate: Item {
                id: bolt
                required property int index
                readonly property bool lit: bolt.index < Math.min(ls.count, 12) || ls.unlocking
                // retract one after another when unlocking
                readonly property real out: ls.unlocking ? (1 - ls.seg(ls.outro, bolt.index * 0.018, 0.12 + bolt.index * 0.018)) : ls.tBolts
                x: ls.cx; y: ls.cy
                rotation: bolt.index * 30
                Rectangle {
                    width: ls.dd * 0.075; height: ls.dd * 0.16
                    x: -width / 2
                    y: -(ls.dd * 0.46 + bolt.out * ls.dd * 0.11)
                    radius: ls.s(4)
                    gradient: Gradient {
                        GradientStop { position: 0; color: bolt.lit ? Qt.lighter(ls.acc, 1.25) : Qt.lighter(ThemeBackend.surface1, 1.2) }
                        GradientStop { position: 1; color: bolt.lit ? ls.acc : ThemeBackend.surface0 }
                    }
                    border.width: ls.s(1); border.color: Qt.alpha(ThemeBackend.crust, 0.6)
                    Rectangle { anchors.fill: parent; radius: parent.radius; color: ls.bad; opacity: ls.flash * 0.85 }
                    opacity: ls.authenticating && !ls.unlocking ? 0.55 + 0.45 * Math.abs(Math.sin(pulse.t * Math.PI + bolt.index * 0.5)) : 1
                }
            }
        }

        // the door plate
        Rectangle {
            id: plate
            width: ls.dd; height: width; radius: width / 2
            x: ls.cx - width / 2; y: ls.cy - height / 2
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(ThemeBackend.surface0, 1.15) }
                GradientStop { position: 1; color: ThemeBackend.crust }
            }
            border.width: ls.s(3); border.color: Qt.alpha(ls.acc, 0.7)
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowBlur: 1.0; shadowOpacity: 0.7; shadowVerticalOffset: ls.s(14) }
        }
        // rivets
        Repeater {
            model: 24
            delegate: Rectangle {
                required property int index
                readonly property real a: index * Math.PI / 12 + Math.PI / 24
                width: ls.s(7); height: width; radius: width / 2
                x: ls.cx + Math.sin(a) * ls.dd * 0.465 - width / 2
                y: ls.cy - Math.cos(a) * ls.dd * 0.465 - height / 2
                color: Qt.alpha(ls.acc, 0.35)
            }
        }

        // a light running round the rim: the seconds
        Item {
            x: ls.cx; y: ls.cy
            visible: ls.showSeconds
            rotation: (parseInt(ls.ss) || 0) * 6
            Behavior on rotation { enabled: !ls.still; RotationAnimation { duration: 900; direction: RotationAnimation.Clockwise; easing.type: Easing.OutCubic } }
            Rectangle {
                width: ls.s(10); height: width; radius: width / 2
                x: -width / 2; y: -ls.dd / 2 + ls.s(1) - height / 2
                color: Qt.lighter(ls.acc, 1.3)
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: ls.acc; shadowBlur: 0.8; shadowOpacity: 1; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            }
        }

        // minutes ring (outer)
        Item {
            id: minRing
            readonly property real r: ls.dd * 0.405
            x: ls.cx; y: ls.cy
            rotation: -((parseInt(ls.mm) || 0) * 6)
            Behavior on rotation { enabled: !ls.still; RotationAnimation { duration: 1200; direction: RotationAnimation.Shortest; easing.type: Easing.OutBack } }
            Repeater {
                model: 60
                delegate: Item {
                    required property int index
                    rotation: index * 6
                    Rectangle {
                        width: ls.s(index % 5 === 0 ? 3 : 1.5); height: ls.s(index % 5 === 0 ? 16 : 8)
                        x: -width / 2; y: -minRing.r - ls.s(26)
                        color: Qt.alpha(ThemeBackend.text, index % 5 === 0 ? 0.75 : 0.3)
                    }
                    Text {
                        visible: index % 5 === 0
                        text: (index < 10 ? "0" : "") + index
                        x: -width / 2; y: -minRing.r + ls.s(2)
                        font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(15); font.weight: Font.DemiBold
                        color: Qt.alpha(ThemeBackend.text, 0.7)
                    }
                }
            }
        }
        // combination ring (turns as you type)
        Item {
            id: combRing
            readonly property real r: ls.dd * 0.30
            x: ls.cx; y: ls.cy
            rotation: ls.comb
            Rectangle {
                width: combRing.r * 2 + ls.s(30); height: width; radius: width / 2
                x: -width / 2; y: -height / 2
                color: Qt.alpha(ThemeBackend.crust, 0.55)
                border.width: ls.s(2); border.color: Qt.alpha(ls.acc, 0.45)
            }
            Repeater {
                model: 40
                delegate: Item {
                    required property int index
                    rotation: index * 9
                    Rectangle {
                        width: ls.s(index % 4 === 0 ? 3 : 1.5); height: ls.s(index % 4 === 0 ? 14 : 7)
                        x: -width / 2; y: -combRing.r - ls.s(13)
                        radius: width / 2
                        color: index % 4 === 0 ? ls.acc : Qt.alpha(ThemeBackend.text, 0.35)
                    }
                }
            }
        }
        // hours ring (inner)
        Item {
            id: hourRing
            readonly property real r: ls.dd * 0.215
            x: ls.cx; y: ls.cy
            rotation: -((parseInt(ls.hh) || 0) * 15)
            Behavior on rotation { enabled: !ls.still; RotationAnimation { duration: 1400; direction: RotationAnimation.Shortest; easing.type: Easing.OutBack } }
            Repeater {
                model: 24
                delegate: Item {
                    required property int index
                    rotation: index * 15
                    Text {
                        text: (index < 10 ? "0" : "") + index
                        x: -width / 2; y: -hourRing.r - height / 2
                        font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(index % 6 === 0 ? 15 : 11); font.weight: Font.Bold
                        color: index % 6 === 0 ? ls.acc : Qt.alpha(ThemeBackend.text, 0.45)
                    }
                }
            }
        }
        // the notch at the top: now
        Canvas {
            width: ls.s(26); height: ls.s(18)
            x: ls.cx - width / 2; y: ls.cy - ls.dd * 0.405 - ls.s(46)
            onPaint: {
                let c = getContext("2d"); c.reset();
                c.fillStyle = ls.acc;
                c.beginPath(); c.moveTo(0, 0); c.lineTo(width, 0); c.lineTo(width / 2, height); c.closePath(); c.fill();
            }
            Connections { target: ThemeBackend; function onMauveChanged() { requestPaint(); } }
        }

        // the handle: three spokes and a hub that spins when the bolts are free
        Item {
            id: handle
            x: ls.cx; y: ls.cy
            rotation: ls.tSpin * 300 + ls.shake * 8
            Repeater {
                model: 3
                delegate: Item {
                    required property int index
                    rotation: index * 120
                    Rectangle {
                        width: ls.s(14); height: ls.dd * 0.15
                        x: -width / 2; y: -ls.dd * 0.105 - height
                        radius: width / 2
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.lighter(ls.acc, 1.2) }
                            GradientStop { position: 1; color: Qt.darker(ls.acc, 1.4) }
                        }
                    }
                    Rectangle {
                        width: ls.s(30); height: width; radius: width / 2
                        x: -width / 2; y: -ls.dd * 0.105 - ls.dd * 0.15 - height / 2
                        color: ls.acc
                        border.width: ls.s(2); border.color: Qt.lighter(ls.acc, 1.3)
                    }
                }
            }
        }
        Rectangle {
            id: hub
            width: ls.dd * 0.23; height: width; radius: width / 2
            x: ls.cx - width / 2; y: ls.cy - height / 2
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(ThemeBackend.surface1, 1.1) }
                GradientStop { position: 1; color: ThemeBackend.base }
            }
            border.width: ls.s(3); border.color: ls.flash > 0.1 ? ls.bad : (ls.unlocking ? ThemeBackend.green : ls.acc)
            Column {
                anchors.centerIn: parent
                spacing: ls.s(-4)
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: ls.hh + ":" + ls.mm
                    font.family: ThemeBackend.fontFamily; font.pixelSize: hub.width * 0.24; font.weight: Font.Black
                    color: ThemeBackend.text
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: ls.unlocking ? "OPEN" : ls.authenticating ? "· · ·" : ls.count > 0 ? ls.count + (ls.count === 1 ? " TURN" : " TURNS") : "LOCKED"
                    font.family: ThemeBackend.fontFamily; font.pixelSize: hub.width * 0.075; font.weight: Font.Bold; font.letterSpacing: ls.s(2)
                    color: ls.unlocking ? ThemeBackend.green : ls.acc
                }
            }
        }
    }

    // ---- the two halves while the door opens: cut from the door, swung apart on their hinges -----------------
    ShaderEffectSource {
        id: leftHalf
        sourceItem: door
        sourceRect: Qt.rect(0, 0, Math.round(ls.cx), ls.height)
        hideSource: ls.outro > 0.44
        live: true
        visible: ls.outro > 0.44
        width: Math.round(ls.cx); height: ls.height
        transform: [
            Rotation { origin.x: 0; origin.y: ls.cy; axis { x: 0; y: 1; z: 0 } angle: ls.tOpen * 70 },
            Translate { x: -ls.tOpen * ls.width * 0.3 }
        ]
        opacity: 1 - ls.seg(ls.outro, 0.85, 1)
    }
    ShaderEffectSource {
        sourceItem: door
        sourceRect: Qt.rect(Math.round(ls.cx), 0, ls.width - Math.round(ls.cx), ls.height)
        hideSource: ls.outro > 0.44
        live: true
        visible: ls.outro > 0.44
        x: Math.round(ls.cx)
        width: ls.width - Math.round(ls.cx); height: ls.height
        transform: [
            Rotation { origin.x: ls.width - Math.round(ls.cx); origin.y: ls.cy; axis { x: 0; y: 1; z: 0 } angle: -ls.tOpen * 70 },
            Translate { x: ls.tOpen * ls.width * 0.3 }
        ]
        opacity: 1 - ls.seg(ls.outro, 0.85, 1)
    }

    // ---- words round the door -------------------------------------------------------------------------------------
    Item {
        id: words
        anchors.fill: parent
        opacity: ls.seg(ls.intro, 0.35, 1) * (1 - ls.seg(ls.outro, 0, 0.3))

        Column {
            x: ls.s(64); y: ls.s(56)
            spacing: ls.s(4)
            Text { text: ls.dateText; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(26); font.weight: Font.Bold; color: ThemeBackend.text }
            Text { visible: ls.showGreeting; text: ls.greeting; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(17); color: ThemeBackend.subtext0 }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: ls.s(64)
            y: ls.s(60)
            spacing: ls.s(10)
            visible: ls.showWeather && Weather.currentTempFormatted !== "--°" && Weather.currentTempFormatted !== ""
            Text { text: Weather.currentIcon; font.family: "Symbols Nerd Font"; font.pixelSize: ls.s(26); color: ls.acc; anchors.verticalCenter: parent.verticalCenter }
            Text { text: Weather.currentTempFormatted; font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(24); font.weight: Font.Bold; color: ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: ls.cy + ls.dd / 2 + ls.dd * 0.2
            text: ls.statusText
            font.family: ThemeBackend.fontFamily; font.pixelSize: ls.s(17); font.weight: Font.DemiBold; font.letterSpacing: ls.s(1)
            color: ls.statusBad ? ls.bad : Qt.alpha(ThemeBackend.text, 0.8)
        }
        LockKitMedia { kit: ls; x: ls.s(48); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(40) }
        LockKitPower { kit: ls; anchors.right: parent.right; anchors.rightMargin: ls.s(48); anchors.bottom: parent.bottom; anchors.bottomMargin: ls.s(44) }
    }

    Item { id: pulse; property real t: 0; NumberAnimation on t { from: 0; to: 1; duration: 900; loops: Animation.Infinite; running: ls.authenticating && !ls.unlocking } }
}
