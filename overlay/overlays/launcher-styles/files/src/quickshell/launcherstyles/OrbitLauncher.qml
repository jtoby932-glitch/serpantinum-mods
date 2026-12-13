import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import "../"

// launcher-styles: Orbit. The search box is a glowing core in the middle of the screen with rings turning round
// it; your apps (or whatever matches) circle it as moons on a tilted orbit, nearer ones bigger and brighter. The
// arrows spin the orbit so the chosen moon swings to the front; it spirals in and out as you open, type and close.
Item {
    id: ob
    property var host: null
    property var eng: null
    readonly property int introMs: 760
    readonly property int outroMs: 360
    readonly property bool horizontal: true

    readonly property color acc: ThemeBackend.mauve
    readonly property color accA: ob.host ? ob.host.hue(ob.acc, 0.1) : ob.acc
    readonly property color accB: ob.host ? ob.host.hue(ob.acc, -0.1) : ob.acc
    readonly property real t: ob.host ? ob.host.shown : 0
    readonly property real lt: ob.host ? ob.host.launchT : 0
    function s(v) { return Scaler.s(v); }
    function dur(ms) { return ob.host ? ob.host.dur(ms) : ms; }

    readonly property int maxMoons: 10
    readonly property var moons: ob.eng ? ob.eng.results.slice(0, ob.maxMoons) : []
    readonly property int n: Math.max(1, ob.moons.length)
    Binding { target: ob.eng; property: "maxResults"; value: ob.maxMoons; when: ob.eng !== null }
    Binding { target: ob.eng; property: "emptyCount"; value: ob.maxMoons; when: ob.eng !== null }

    readonly property real cx: ob.width / 2
    readonly property real cy: ob.height * 0.44
    readonly property real rx: Math.min(ob.width * 0.31, ob.s(560))
    readonly property real ry: ob.rx * 0.34
    readonly property real coreR: ob.s(96)

    // the orbit turns so the chosen moon sits at the front (angle pi/2 is nearest the viewer)
    property real spin: Math.PI / 2
    property real target: Math.PI / 2
    function aim() {
        if (!ob.eng) return;
        let goal = Math.PI / 2 - Math.max(0, ob.eng.selected) * 2 * Math.PI / ob.n;
        while (goal - ob.spin > Math.PI) goal -= 2 * Math.PI;
        while (goal - ob.spin < -Math.PI) goal += 2 * Math.PI;
        ob.target = goal;
        if (ob.host && ob.host.still) { ob.spin = goal; return; }
        spinAnim.from = ob.spin; spinAnim.to = goal; spinAnim.restart();
    }
    NumberAnimation { id: spinAnim; target: ob; property: "spin"; duration: ob.dur(560); easing.type: Easing.OutBack; easing.overshoot: 1.1 }

    // results arriving: moons spiral out from the core
    property real burst: 1
    NumberAnimation { id: burstAnim; target: ob; property: "burst"; from: 0; to: 1; duration: ob.dur(720); easing.type: Easing.OutCubic }
    property real sway: 0
    NumberAnimation on sway { from: 0; to: Math.PI * 2; duration: 9000; loops: Animation.Infinite; running: ob.host && ob.host.overlayOpen && !ob.host.still }

    Connections {
        target: ob.eng
        function onSelectedChanged() { ob.aim(); }
        function onVersionChanged() {
            ob.spin = Math.PI / 2; ob.aim();
            if (!ob.host.still) burstAnim.restart();
            if (ob.eng.query !== "" && !ob.host.still) pulseAnim.restart();
        }
    }

    // ---- the sky ---------------------------------------------------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        opacity: ob.t
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(ThemeBackend.crust, 0.35) }
            GradientStop { position: 1; color: Qt.alpha(ThemeBackend.crust, 0.6) }
        }
    }
    Shape {
        // the core's light falling on everything
        anchors.fill: parent
        opacity: ob.t
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: ob.cx; centerY: ob.cy; centerRadius: ob.rx * 1.25
                focalX: ob.cx; focalY: ob.cy
                GradientStop { position: 0.0; color: Qt.alpha(ob.acc, 0.16) }
                GradientStop { position: 0.45; color: Qt.alpha(ob.acc, 0.05) }
                GradientStop { position: 1.0; color: "transparent" }
            }
            startX: 0; startY: 0
            PathLine { x: ob.width; y: 0 }
            PathLine { x: ob.width; y: ob.height }
            PathLine { x: 0; y: ob.height }
            PathLine { x: 0; y: 0 }
        }
    }
    Repeater {
        model: 70
        delegate: Rectangle {
            id: star
            required property int index
            readonly property real rnd1: (Math.sin(index * 12.9898) * 43758.5453) % 1
            readonly property real rnd2: (Math.sin(index * 78.233) * 12543.123) % 1
            readonly property real rnd3: (Math.sin(index * 3.71) * 9113.77) % 1
            width: ob.s(1.5 + 2 * Math.abs(rnd3)); height: width; radius: width / 2
            x: Math.abs(rnd1) * ob.width; y: Math.abs(rnd2) * ob.height
            color: index % 3 === 0 ? ob.acc : "#ffffff"
            property real tw: 0.5
            opacity: ob.t * (0.15 + 0.55 * tw)
            SequentialAnimation on tw {
                loops: Animation.Infinite; running: ob.host && ob.host.overlayOpen && !ob.host.still
                NumberAnimation { to: 1; duration: 900 + Math.abs(star.rnd3) * 2400; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 900 + Math.abs(star.rnd1) * 2400; easing.type: Easing.InOutSine }
            }
        }
    }

    // the orbit's path
    Shape {
        anchors.fill: parent
        opacity: 0.55 * ob.host.seg(ob.t, 0.2, 1)
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: Math.max(1, ob.s(1.5))
            strokeColor: Qt.alpha(ob.acc, 0.45)
            fillColor: "transparent"
            PathAngleArc { centerX: ob.cx; centerY: ob.cy; radiusX: ob.rx * ob.host.outC(ob.t); radiusY: ob.ry * ob.host.outC(ob.t); startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeWidth: Math.max(1, ob.s(1))
            strokeColor: Qt.alpha(ob.acc, 0.18)
            fillColor: "transparent"
            strokeStyle: ShapePath.DashLine
            dashPattern: [2, 6]
            PathAngleArc { centerX: ob.cx; centerY: ob.cy; radiusX: ob.rx * 1.22 * ob.host.outC(ob.t); radiusY: ob.ry * 1.22 * ob.host.outC(ob.t); startAngle: 0; sweepAngle: 360 }
        }
    }

    // ---- moons -------------------------------------------------------------------------------------------------------
    Repeater {
        model: ob.moons
        delegate: Item {
            id: moon
            required property var modelData
            required property int index
            readonly property bool sel: ob.eng.selected === index
            readonly property real k: Math.min(ob.burst * 1.15 - index * 0.04, 1) * ob.host.outC(ob.t)
            readonly property real kk: Math.max(0, Math.min(1, moon.k))
            readonly property real a: ob.spin + index * 2 * Math.PI / ob.n + (1 - moon.kk) * 2.2 + 0.03 * Math.sin(ob.sway + index)
            readonly property real depth: (Math.sin(moon.a) + 1) / 2
            readonly property real launch: moon.sel && ob.lt > 0 ? ob.lt : 0
            readonly property real size: ob.s(70) * (0.5 + 0.62 * moon.depth) * (moon.sel ? 1.18 : 1) * (1 + 1.4 * moon.launch)
            width: moon.size; height: moon.size
            x: ob.cx + Math.cos(moon.a) * ob.rx * moon.kk * (1 - moon.launch) - width / 2
            y: ob.cy + Math.sin(moon.a) * ob.ry * moon.kk * (1 - moon.launch) - height / 2
            z: Math.sin(moon.a) < 0 ? 1 + moon.depth : 20 + moon.depth
            opacity: moon.kk * (0.3 + 0.7 * moon.depth) * (1 - moon.launch) * (ob.lt > 0 && !moon.sel ? 1 - ob.lt : 1)

            RectangularShadow {
                anchors.fill: plate
                radius: plate.radius; blur: ob.s(34)
                color: Qt.alpha(ob.acc, moon.sel ? 0.7 : 0.18 * moon.depth)
            }
            Rectangle {
                id: plate
                anchors.fill: parent
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.tint(ThemeBackend.surface0, Qt.alpha(ob.acc, moon.sel ? 0.3 : 0.12)) }
                    GradientStop { position: 1; color: Qt.tint(ThemeBackend.crust, Qt.alpha(ob.acc, 0.06)) }
                }
                border.width: moon.sel ? Math.max(2, ob.s(2.5)) : Math.max(1, ob.s(1))
                border.color: moon.sel ? Qt.lighter(ob.acc, 1.2) : Qt.alpha(ob.acc, 0.35)
                SerpSheen { radius: plate.radius; lit: false; wash: moon.sel ? 0.08 : 0.05 }
            }
            LauncherIcon {
                anchors.centerIn: parent
                width: parent.width * 0.58; height: width
                icon: moon.modelData.icon; glyph: moon.modelData.fontIcon; glyphColor: ob.acc
            }
            // a ring of light round the chosen moon
            Rectangle {
                visible: moon.sel
                anchors.centerIn: parent
                width: parent.width * (1.3 + 0.15 * ring.v); height: width; radius: width / 2
                color: "transparent"
                border.width: Math.max(1, ob.s(1.5))
                border.color: Qt.alpha(ob.acc, 0.8 * (1 - ring.v))
                QtObject { id: ring; property real v: 0 }
                SequentialAnimation {
                    loops: Animation.Infinite; running: moon.sel && !ob.host.still && ob.host.overlayOpen
                    NumberAnimation { target: ring; property: "v"; from: 0; to: 1; duration: 1400; easing.type: Easing.OutCubic }
                }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ob.eng.activate(moon.index)
            }
        }
    }

    // ---- the core ------------------------------------------------------------------------------------------------------
    Item {
        id: core
        z: 10
        width: ob.coreR * 2; height: width
        x: ob.cx - width / 2; y: ob.cy - height / 2
        scale: ob.host.outBack(ob.host.seg(ob.t, 0, 0.7)) * (1 + 0.07 * pulse.v) * (1 - 0.2 * ob.lt)
        opacity: Math.min(1, ob.t * 2)

        RectangularShadow {
            anchors.fill: body
            radius: body.radius; blur: ob.s(60); spread: ob.s(4)
            color: Qt.alpha(ob.acc, 0.45 + 0.35 * pulse.v)
        }
        Rectangle {
            id: body
            anchors.fill: parent
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.tint(ThemeBackend.base, Qt.alpha(ob.acc, 0.22)) }
                GradientStop { position: 1; color: Qt.tint(ThemeBackend.crust, Qt.alpha(ob.acc, 0.1)) }
            }
            border.width: Math.max(2, ob.s(2))
            border.color: ob.acc
            SerpSheen { radius: body.radius; lit: false; wash: 0.06; tint: Qt.lighter(ob.acc, 1.5) }
        }
        // two rings turning opposite ways
        Shape {
            anchors.centerIn: parent
            width: parent.width * 1.34; height: width
            preferredRendererType: Shape.CurveRenderer
            RotationAnimation on rotation { from: 0; to: 360; duration: 24000; loops: Animation.Infinite; running: ob.host.overlayOpen && !ob.host.still }
            ShapePath {
                strokeWidth: Math.max(2, ob.s(3)); strokeColor: Qt.alpha(ob.accA, 0.85); fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: core.width * 0.67; centerY: core.width * 0.67; radiusX: core.width * 0.62; radiusY: radiusX; startAngle: -20; sweepAngle: 70 }
            }
            ShapePath {
                strokeWidth: Math.max(2, ob.s(3)); strokeColor: Qt.alpha(ob.accB, 0.85); fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: core.width * 0.67; centerY: core.width * 0.67; radiusX: core.width * 0.62; radiusY: radiusX; startAngle: 160; sweepAngle: 70 }
            }
        }
        Shape {
            anchors.centerIn: parent
            width: parent.width * 1.6; height: width
            preferredRendererType: Shape.CurveRenderer
            RotationAnimation on rotation { from: 360; to: 0; duration: 40000; loops: Animation.Infinite; running: ob.host.overlayOpen && !ob.host.still }
            ShapePath {
                strokeWidth: Math.max(1, ob.s(1.5)); strokeColor: Qt.alpha(ob.acc, 0.4); fillColor: "transparent"
                strokeStyle: ShapePath.DashLine; dashPattern: [1, 5]
                PathAngleArc { centerX: core.width * 0.8; centerY: core.width * 0.8; radiusX: core.width * 0.76; radiusY: radiusX; startAngle: 0; sweepAngle: 300 }
            }
        }

        Text {
            id: coreGlyph
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * (ob.eng && ob.eng.query === "" ? 0.27 : 0.16)
            text: ob.eng && ob.eng.query.startsWith(">") ? "󰆍" : (ob.eng && ob.eng.query.startsWith("?") ? "󰖟" : (ob.eng && ob.eng.query.startsWith(":") ? "󰞅" : "󰍉"))
            font.family: "Symbols Nerd Font"; font.pixelSize: ob.eng && ob.eng.query === "" ? ob.s(40) : ob.s(22)
            color: ob.acc
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
        Text {
            id: q
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * (ob.eng && ob.eng.query === "" ? 0.6 : 0.4)
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            text: ob.eng && ob.eng.query !== "" ? ob.eng.query : "type"
            elide: Text.ElideLeft
            font.family: ThemeBackend.fontFamily
            font.pixelSize: ob.eng && ob.eng.query.length > 8 ? ob.s(17) : ob.s(22)
            font.weight: Font.Bold
            font.letterSpacing: ob.eng && ob.eng.query === "" ? ob.s(4) : 0
            color: ob.eng && ob.eng.query !== "" ? ThemeBackend.text : Qt.alpha(ThemeBackend.subtext0, 0.7)
            Rectangle {
                visible: ob.eng && ob.eng.query !== ""
                width: Math.max(2, ob.s(2.5)); height: parent.font.pixelSize * 1.1; radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: (parent.width + Math.min(parent.width, parent.contentWidth)) / 2 + ob.s(3)
                color: ob.acc
                SequentialAnimation on opacity {
                    loops: Animation.Infinite; running: ob.host && ob.host.overlayOpen
                    NumberAnimation { to: 1; duration: 0 }
                    PauseAnimation { duration: 520 }
                    NumberAnimation { to: 0.1; duration: 180 }
                    PauseAnimation { duration: 320 }
                    NumberAnimation { to: 1; duration: 180 }
                }
            }
        }
        Text {
            visible: ob.eng && ob.eng.query !== "" && ob.eng.results.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.66
            text: ob.eng ? Math.min(ob.eng.results.length, ob.maxMoons) + (ob.eng.results.length === 1 ? " match" : " matches") : ""
            font.family: ThemeBackend.fontFamily; font.pixelSize: ob.s(11); font.weight: Font.Bold; font.letterSpacing: ob.s(1.5)
            color: Qt.alpha(ob.acc, 0.85)
        }
    }

    // ---- the chosen one's name, below the orbit ------------------------------------------------------------------------
    Column {
        id: label
        z: 30
        anchors.horizontalCenter: parent.horizontalCenter
        y: ob.cy + ob.ry + ob.s(78) + ob.s(16) * (1 - ob.host.outC(ob.t))
        spacing: ob.s(8)
        opacity: ob.host.seg(ob.t, 0.35, 1) * (1 - ob.lt)
        readonly property var cur: ob.eng ? ob.eng.current : null

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: label.cur && label.cur.section !== ""
            height: ob.s(24); width: secT.implicitWidth + ob.s(20); radius: height / 2
            color: Qt.alpha(ob.acc, 0.16)
            border.width: 1; border.color: Qt.alpha(ob.acc, 0.4)
            Text {
                id: secT
                anchors.centerIn: parent
                text: label.cur ? label.cur.section.toUpperCase() : ""
                font.family: ThemeBackend.fontFamily; font.pixelSize: ob.s(11); font.weight: Font.Bold; font.letterSpacing: ob.s(2)
                color: ob.acc
            }
        }
        Text {
            id: nameT
            anchors.horizontalCenter: parent.horizontalCenter
            text: label.cur ? label.cur.name : ""
            font.family: ThemeBackend.fontFamily; font.pixelSize: ob.s(34); font.weight: Font.Bold
            color: ThemeBackend.text
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.alpha(ob.acc, 0.8); shadowBlur: 0.8; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, ob.width * 0.5)
            horizontalAlignment: Text.AlignHCenter
            visible: text !== ""
            text: label.cur ? label.cur.description : ""
            elide: Text.ElideRight
            font.family: ThemeBackend.fontFamily; font.pixelSize: ob.s(14)
            color: ThemeBackend.subtext0
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: ob.s(8)
            visible: ob.eng && ob.eng.actions.length > 0
            topPadding: ob.s(6)
            Repeater {
                model: ob.eng && ob.eng.actionsOpen ? ob.eng.actions : []
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool on: ob.eng.actionIndex === index
                    height: ob.s(34); width: at.implicitWidth + ob.s(26); radius: height / 2
                    color: on ? ob.acc : Qt.alpha(ob.acc, 0.14)
                    border.width: 1; border.color: Qt.alpha(ob.acc, 0.5)
                    Text { id: at; anchors.centerIn: parent; text: parent.modelData.name; font.family: ThemeBackend.fontFamily; font.pixelSize: ob.s(13); font.weight: Font.Bold; color: parent.on ? ThemeBackend.crust : ThemeBackend.text }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ob.eng.runAction(parent.modelData.index) }
                }
            }
            Text {
                visible: ob.eng && !ob.eng.actionsOpen
                text: "Tab  for quick actions"
                font.family: ThemeBackend.fontFamily; font.pixelSize: ob.s(12)
                color: Qt.alpha(ob.acc, 0.8)
            }
        }
    }

    Row {
        z: 30
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: ob.s(128)   // serp: clear of the dock
        spacing: ob.s(18)
        opacity: 0.75 * ob.host.seg(ob.t, 0.5, 1)
        Repeater {
            model: [["← →", "spin"], ["↵", "open"], ["Tab", "actions"], [">", "run"], ["?", "web"], [":", "emoji"]]
            delegate: Row {
                required property var modelData
                spacing: ob.s(6)
                Rectangle {
                    width: Math.max(height, k.implicitWidth + ob.s(12)); height: ob.s(22); radius: height / 2
                    color: Qt.alpha(ob.acc, 0.14)
                    Text { id: k; anchors.centerIn: parent; text: parent.parent.modelData[0]; font.family: ThemeBackend.fontFamily; font.pixelSize: ob.s(11); font.weight: Font.Bold; color: ob.acc }
                }
                Text { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; font.family: ThemeBackend.fontFamily; font.pixelSize: ob.s(12); color: ThemeBackend.subtext0 }
            }
        }
    }

    // the wheel spins the orbit too
    WheelHandler {
        onWheel: event => { if (ob.eng) ob.eng.move(event.angleDelta.y > 0 ? -1 : 1); }
    }

    QtObject { id: pulse; property real v: 0 }
    SequentialAnimation {
        id: pulseAnim
        NumberAnimation { target: pulse; property: "v"; to: 1; duration: ob.dur(80) }
        NumberAnimation { target: pulse; property: "v"; to: 0; duration: ob.dur(420); easing.type: Easing.OutCubic }
    }
}
