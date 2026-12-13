import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import "../"

// launcher-styles: Carousel. Big app cards stand on a glossy shelf across the middle of the screen, the chosen one
// facing you and the rest turned away on either side, each with a reflection in the shelf. The arrows (or the
// wheel) slide the shelf; typing reshuffles it, the cards dropping into place one after another.
Item {
    id: cr
    property var host: null
    property var eng: null
    readonly property int introMs: 620
    readonly property int outroMs: 300
    readonly property bool horizontal: true

    readonly property color acc: ThemeBackend.mauve
    readonly property real t: cr.host ? cr.host.shown : 0
    readonly property real lt: cr.host ? cr.host.launchT : 0
    function s(v) { return Scaler.s(v); }
    function dur(ms) { return cr.host ? cr.host.dur(ms) : ms; }

    readonly property int maxCards: 15
    readonly property var cards: cr.eng ? cr.eng.results.slice(0, cr.maxCards) : []
    Binding { target: cr.eng; property: "maxResults"; value: cr.maxCards; when: cr.eng !== null }
    Binding { target: cr.eng; property: "emptyCount"; value: 12; when: cr.eng !== null }

    readonly property real cx: cr.width / 2
    readonly property real shelfY: cr.height * 0.54          // where the cards stand
    readonly property real card: cr.s(176)

    // the shelf position follows the selection smoothly
    property real pos: 0
    NumberAnimation { id: posAnim; target: cr; property: "pos"; duration: cr.dur(420); easing.type: Easing.OutCubic }
    property real drop: 1
    NumberAnimation { id: dropAnim; target: cr; property: "drop"; from: 0; to: 1; duration: cr.dur(700); easing.type: Easing.Linear }
    Connections {
        target: cr.eng
        function onSelectedChanged() {
            if (cr.host.still) { cr.pos = Math.max(0, cr.eng.selected); return; }
            posAnim.from = cr.pos; posAnim.to = Math.max(0, cr.eng.selected); posAnim.restart();
        }
        function onVersionChanged() {
            posAnim.stop(); cr.pos = Math.max(0, cr.eng.selected);
            if (!cr.host.still) dropAnim.restart();
        }
    }

    // ---- the search line ------------------------------------------------------------------------------------------
    Item {
        id: search
        width: Math.min(cr.s(820), cr.width * 0.6)
        height: cr.s(80)
        x: (cr.width - width) / 2
        y: cr.height * 0.17 - cr.s(20) * (1 - cr.host.outC(cr.t))
        opacity: Math.min(1, cr.t * 1.5) * (1 - cr.lt)

        Text {
            id: qt
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: line.top; anchors.bottomMargin: cr.s(12)
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: cr.eng && cr.eng.query !== "" ? cr.eng.query : "Type to search"
            elide: Text.ElideLeft
            font.family: ThemeBackend.fontFamily; font.pixelSize: cr.s(38); font.weight: cr.eng && cr.eng.query !== "" ? Font.Bold : Font.Light
            font.letterSpacing: cr.eng && cr.eng.query !== "" ? 0 : cr.s(2)
            color: cr.eng && cr.eng.query !== "" ? ThemeBackend.text : Qt.alpha(ThemeBackend.subtext0, 0.85)
            Rectangle {
                visible: cr.eng && cr.eng.query !== ""
                width: Math.max(2, cr.s(3)); height: parent.font.pixelSize * 1.05; radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: (parent.width + Math.min(parent.width, parent.contentWidth)) / 2 + cr.s(4)
                color: cr.acc
                SequentialAnimation on opacity {
                    loops: Animation.Infinite; running: cr.host && cr.host.overlayOpen
                    NumberAnimation { to: 1; duration: 0 }
                    PauseAnimation { duration: 520 }
                    NumberAnimation { to: 0.1; duration: 180 }
                    PauseAnimation { duration: 320 }
                    NumberAnimation { to: 1; duration: 180 }
                }
            }
        }
        // the underline grows from the middle and flares on each key
        Rectangle {
            id: line
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: parent.width * cr.host.outC(cr.host.seg(cr.t, 0.1, 0.8)) * (0.35 + 0.65 * Math.min(1, (cr.eng ? cr.eng.query.length : 0) / 10 + 0.2))
            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            height: Math.max(2, cr.s(2.5)); radius: height / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: cr.acc }
                GradientStop { position: 1; color: "transparent" }
            }
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: cr.acc; shadowBlur: 0.7 + 0.3 * flare.v; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
        }
    }

    // ---- the shelf ---------------------------------------------------------------------------------------------------
    Rectangle {
        // floor sheen the cards stand on
        width: cr.width * 0.8 * cr.host.outC(cr.t); height: cr.s(2)
        x: cr.cx - width / 2; y: cr.shelfY + cr.card / 2 + cr.s(6)
        opacity: 0.8 * (1 - cr.lt)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.alpha(cr.acc, 0.8) }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    Shape {
        // a pool of light on the shelf, fading out on every side
        width: cr.width * 0.8; height: width
        x: cr.cx - width / 2; y: cr.shelfY + cr.card / 2 + cr.s(8) - height / 2
        opacity: 0.8 * cr.t * (1 - cr.lt)
        transform: Scale { origin.x: cr.width * 0.4; origin.y: cr.width * 0.4; yScale: 0.14 }
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: cr.width * 0.4; centerY: cr.width * 0.4; centerRadius: cr.width * 0.4
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: Qt.alpha(cr.acc, 0.16) }
                GradientStop { position: 1; color: "transparent" }
            }
            PathAngleArc { centerX: cr.width * 0.4; centerY: cr.width * 0.4; radiusX: cr.width * 0.4; radiusY: cr.width * 0.4; startAngle: 0; sweepAngle: 360 }
        }
    }

    Repeater {
        model: cr.cards
        delegate: Item {
            id: cd
            required property var modelData
            required property int index
            readonly property real d: cd.index - cr.pos
            readonly property real ad: Math.abs(cd.d)
            readonly property real sd: cd.d === 0 ? 0 : cd.d / cd.ad
            readonly property bool sel: cr.eng.selected === cd.index
            // dropping in: each card a little after the one before
            readonly property real di: cr.host.outBack(Math.max(0, Math.min(1, cr.drop * 1.6 - Math.min(cd.ad, 6) * 0.1)))
            readonly property real ti: cr.host.outC(cr.host.seg(cr.t, Math.min(cd.ad, 5) * 0.06, 0.7 + Math.min(cd.ad, 5) * 0.06))
            readonly property real enter: Math.min(cd.di, cd.ti)
            readonly property real launch: cd.sel ? cr.lt : 0
            width: cr.card; height: cr.card * 1.9
            x: cr.cx - width / 2 + (cd.ad <= 1 ? cd.d * cr.card * 1.22 : cd.sd * (cr.card * 1.22 + (cd.ad - 1) * cr.card * 0.52))
            y: cr.shelfY - cr.card / 2 - cr.s(90) * (1 - cd.enter)
            z: 100 - cd.ad
            visible: cd.ad < 6.5
            opacity: Math.max(0, Math.min(1, cd.enter * 1.5)) * Math.max(0, 1 - Math.max(0, cd.ad - 4) / 2.5) * (cr.lt > 0 && !cd.sel ? 1 - cr.lt : 1) * (1 - cd.launch * 0.9)
            scale: (1 - 0.2 * Math.min(1, cd.ad)) * (1 + 0.5 * cd.launch)
            transform: Rotation {
                origin.x: cd.width / 2; origin.y: cr.card / 2
                axis { x: 0; y: 1; z: 0 }
                angle: -Math.max(-1, Math.min(1, cd.d)) * 58
            }

            Item {
                id: face
                width: cr.card; height: cr.card
                RectangularShadow {
                    anchors.fill: plate
                    radius: plate.radius; blur: cr.s(40)
                    color: Qt.alpha(cr.acc, cd.sel ? 0.55 : 0.0)
                }
                Rectangle {
                    id: plate
                    anchors.fill: parent
                    radius: cr.s(30)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.tint(ThemeBackend.surface0, Qt.alpha(cr.acc, cd.sel ? 0.28 : 0.1)) }
                        GradientStop { position: 1; color: Qt.tint(ThemeBackend.base, Qt.alpha(cr.acc, 0.05)) }
                    }
                    border.width: cd.sel ? Math.max(2, cr.s(2.5)) : 1
                    border.color: cd.sel ? Qt.lighter(cr.acc, 1.2) : Qt.alpha(cr.acc, SerpLook.finishRefined ? 0.34 : 0.25)
                    SerpSheen { radius: plate.radius; lit: false; strength: 1.3 }
                    // a sheen across the top half
                    Rectangle {
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: parent.border.width
                        height: parent.height * 0.48
                        radius: parent.radius - parent.border.width
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.alpha("#ffffff", 0.08) }
                            GradientStop { position: 1; color: "transparent" }
                        }
                    }
                }
                LauncherIcon {
                    anchors.centerIn: parent
                    width: cr.card * 0.56; height: width
                    icon: cd.modelData.icon; glyph: cd.modelData.fontIcon; glyphColor: cr.acc
                }
            }
            // its reflection in the shelf, fading away
            Item {
                id: refl
                y: cr.card + cr.s(14)
                width: cr.card; height: cr.card
                opacity: 0.28
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: fadeMask; maskThresholdMin: 0.35; maskSpreadAtMin: 1.0 }
                ShaderEffectSource {
                    anchors.fill: parent
                    sourceItem: face
                    live: true
                    hideSource: false
                    transform: Scale { origin.y: cr.card / 2; yScale: -1 }
                }
            }
            Rectangle {
                id: fadeMask
                width: cr.card; height: cr.card
                visible: false
                layer.enabled: true
                gradient: Gradient {
                    GradientStop { position: 0; color: "white" }
                    GradientStop { position: 0.4; color: "transparent" }   // fades out before the name below it
                }
            }
            MouseArea {
                width: cr.card; height: cr.card
                cursorShape: Qt.PointingHandCursor
                onClicked: { if (cd.sel) cr.eng.activate(cd.index); else cr.eng.selected = cd.index; }
            }
        }
    }

    // ---- the chosen card's name -------------------------------------------------------------------------------------
    Column {
        id: label
        z: 200
        anchors.horizontalCenter: parent.horizontalCenter
        y: cr.shelfY + cr.card * 0.5 + cr.s(14) + cr.card * 0.62
        spacing: cr.s(8)
        opacity: cr.host.seg(cr.t, 0.4, 1) * (1 - cr.lt)
        readonly property var cur: cr.eng ? cr.eng.current : null
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: label.cur ? label.cur.name : ""
            font.family: ThemeBackend.fontFamily; font.pixelSize: cr.s(30); font.weight: Font.Bold
            color: ThemeBackend.text
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: cr.s(10)
            Rectangle {
                visible: label.cur && label.cur.section !== ""
                height: cr.s(22); width: secT.implicitWidth + cr.s(18); radius: height / 2
                color: Qt.alpha(cr.acc, 0.16)
                anchors.verticalCenter: parent.verticalCenter
                Text { id: secT; anchors.centerIn: parent; text: label.cur ? label.cur.section.toUpperCase() : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: cr.s(10); font.weight: Font.Bold; font.letterSpacing: cr.s(2); color: cr.acc }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, cr.width * 0.4)
                elide: Text.ElideRight
                visible: text !== ""
                text: label.cur ? label.cur.description : ""
                font.family: ThemeBackend.fontFamily; font.pixelSize: cr.s(14)
                color: ThemeBackend.subtext0
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: cr.s(8)
            topPadding: cr.s(6)
            visible: cr.eng && cr.eng.actions.length > 0
            Repeater {
                model: cr.eng && cr.eng.actionsOpen ? cr.eng.actions : []
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool on: cr.eng.actionIndex === index
                    height: cr.s(34); width: at.implicitWidth + cr.s(26); radius: height / 2
                    color: on ? cr.acc : Qt.alpha(cr.acc, 0.14)
                    Text { id: at; anchors.centerIn: parent; text: parent.modelData.name; font.family: ThemeBackend.fontFamily; font.pixelSize: cr.s(13); font.weight: Font.Bold; color: parent.on ? ThemeBackend.crust : ThemeBackend.text }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cr.eng.runAction(parent.modelData.index) }
                }
            }
            Text {
                visible: cr.eng && !cr.eng.actionsOpen
                text: "Tab  for quick actions"
                font.family: ThemeBackend.fontFamily; font.pixelSize: cr.s(12)
                color: Qt.alpha(cr.acc, 0.8)
            }
        }
    }

    Row {
        z: 200
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: cr.s(128)   // serp: clear of the dock
        spacing: cr.s(18)
        opacity: 0.75 * cr.host.seg(cr.t, 0.5, 1)
        Repeater {
            model: [["← →", "slide"], ["↵", "open"], ["Tab", "actions"], [">", "run"], ["?", "web"], [":", "emoji"]]
            delegate: Row {
                required property var modelData
                spacing: cr.s(6)
                Rectangle {
                    width: Math.max(height, k.implicitWidth + cr.s(12)); height: cr.s(22); radius: cr.s(7)
                    color: Qt.alpha(cr.acc, 0.14)
                    Text { id: k; anchors.centerIn: parent; text: parent.parent.modelData[0]; font.family: ThemeBackend.fontFamily; font.pixelSize: cr.s(11); font.weight: Font.Bold; color: cr.acc }
                }
                Text { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; font.family: ThemeBackend.fontFamily; font.pixelSize: cr.s(12); color: ThemeBackend.subtext0 }
            }
        }
    }

    WheelHandler { onWheel: event => { if (cr.eng) cr.eng.move(event.angleDelta.y > 0 ? -1 : 1); } }

    QtObject { id: flare; property real v: 0 }
    SequentialAnimation {
        id: flareAnim
        NumberAnimation { target: flare; property: "v"; to: 1; duration: cr.dur(60) }
        NumberAnimation { target: flare; property: "v"; to: 0; duration: cr.dur(380); easing.type: Easing.OutCubic }
    }
    Connections { target: cr.eng; function onQueryChanged() { if (!cr.host.still) flareAnim.restart(); } }
}
