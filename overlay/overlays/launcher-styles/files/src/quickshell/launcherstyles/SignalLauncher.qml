import QtQuick
import QtQuick.Effects
import Quickshell
import "../"

// launcher-styles: Signal, matching the Signal lock screen and boot menu. An old CRT terminal: it switches on from a
// dot to a line to a picture, types out a short log, and lists results as phosphor text lines that type themselves
// out, the chosen one in reverse video. Every key tears the picture for a moment; closing switches the tube off.
Item {
    id: sg
    property var host: null
    property var eng: null
    readonly property int introMs: 760
    readonly property int outroMs: 440
    readonly property bool horizontal: false

    readonly property color phos: Qt.lighter(ThemeBackend.mauve, 1.15)
    readonly property color dimPhos: Qt.darker(ThemeBackend.mauve, 1.9)
    readonly property string mono: "CaskaydiaCove NFM"
    readonly property real t: sg.host ? sg.host.shown : 0
    readonly property real lt: sg.host ? sg.host.launchT : 0
    function s(v) { return Scaler.s(v); }
    function dur(ms) { return sg.host ? sg.host.dur(ms) : ms; }

    readonly property int maxLines: 12
    Binding { target: sg.eng; property: "maxResults"; value: sg.maxLines; when: sg.eng !== null }
    Binding { target: sg.eng; property: "emptyCount"; value: 10; when: sg.eng !== null }

    readonly property var tags: ({ app: "APP ", widget: "APP ", setting: "SET ", window: "WIN ", file: "FILE", emoji: "EMO ", calc: "CALC", command: "RUN ", search: "WEB ", hint: "... " })
    readonly property real fs: sg.s(19)
    readonly property real lineH: sg.fs * 1.6

    // CRT state
    property real time: 0
    NumberAnimation on time { from: 0; to: 1000; duration: 1000000; loops: Animation.Infinite; running: sg.host && sg.host.visible }
    property real glitch: 0
    property real flick: 0
    SequentialAnimation {
        id: glitchAnim
        NumberAnimation { target: sg; property: "glitch"; to: 0.55; duration: sg.dur(40) }
        NumberAnimation { target: sg; property: "glitch"; to: 0; duration: sg.dur(260); easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: flickAnim
        NumberAnimation { target: sg; property: "flick"; to: 1; duration: sg.dur(30) }
        NumberAnimation { target: sg; property: "flick"; to: 0; duration: sg.dur(160) }
    }
    Connections {
        target: sg.eng
        function onQueryChanged() { if (!sg.host.still) glitchAnim.restart(); }
        function onSelectedChanged() { if (!sg.host.still) flickAnim.restart(); }
        function onLaunched() { if (!sg.host.still) { sg.glitch = 1; glitchAnim.restart(); } }
    }

    readonly property real panelW: Math.min(sg.s(1060), sg.width * 0.62)
    readonly property real panelH: sg.s(640)

    // the cabinet the tube sits in
    Rectangle {
        id: bezel
        width: sg.panelW + sg.s(44); height: sg.panelH + sg.s(44)
        x: (sg.width - width) / 2; y: sg.height * 0.14 - sg.s(22)
        radius: sg.s(34)
        opacity: Math.min(1, sg.t * 2.5)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint("#16161a", Qt.alpha(sg.phos, 0.06)) }
            GradientStop { position: 1; color: "#08080a" }
        }
        border.width: 1; border.color: Qt.alpha(sg.phos, SerpLook.finishRefined ? 0.32 : 0.25)
        SerpSheen { radius: bezel.radius; tint: sg.phos; strength: 1.1; wash: 0.025 }
        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; blur: sg.s(50); color: Qt.alpha(sg.phos, 0.18 * sg.t) }
        Text {
            anchors.right: parent.right; anchors.rightMargin: sg.s(36)
            anchors.bottom: parent.bottom; anchors.bottomMargin: sg.s(5)
            text: "SRP-1985  ●"
            font.family: sg.mono; font.pixelSize: sg.s(10); font.letterSpacing: sg.s(2)
            color: Qt.alpha(sg.phos, 0.5 + 0.5 * sg.host.seg(sg.t, 0.5, 1))
        }
    }

    // ---- the picture (drawn hidden, shown through the CRT shader) ----------------------------------------------
    Rectangle {
        id: tube
        x: bezel.x + sg.s(22); y: bezel.y + sg.s(22)
        width: sg.panelW; height: sg.panelH
        color: "#050507"
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.darker(sg.phos, 9) }
            GradientStop { position: 1; color: Qt.darker(sg.phos, 14) }
        }

        Column {
            id: term
            x: sg.s(34); y: sg.s(28)
            width: parent.width - sg.s(68)
            spacing: 0

            Row {
                width: parent.width
                Text { text: "SERPANTINUM // LAUNCH LINK"; font.family: sg.mono; font.pixelSize: sg.fs; font.bold: true; color: sg.phos; width: parent.width - clock.width }
                Text { id: clock; text: (sg.eng && sg.eng.open ? Qt.formatTime(new Date(), "hh:mm") : "") + "  "; font.family: sg.mono; font.pixelSize: sg.fs; color: sg.dimPhos.hslLightness < 0.2 ? Qt.lighter(sg.dimPhos, 2) : sg.dimPhos }
            }
            Item { width: 1; height: sg.lineH * 0.4 }
            Repeater {
                model: sg.eng ? [
                    "[ OK ] " + sg.eng.allApps.length + " apps indexed",
                    "[ OK ] " + ((WindowTracker.windows || []).length) + " windows on the line",
                    "[ .. ] awaiting input"
                ] : []
                delegate: Text {
                    required property string modelData
                    required property int index
                    readonly property real rv: sg.host.seg(sg.t, 0.55 + index * 0.12, 0.75 + index * 0.12)
                    text: modelData.substring(0, Math.ceil(modelData.length * rv))
                    font.family: sg.mono; font.pixelSize: sg.fs * 0.85
                    color: Qt.lighter(sg.dimPhos, 1.8)
                    height: sg.lineH * 0.85
                }
            }
            Item { width: 1; height: sg.lineH * 0.5 }
            // the prompt
            Row {
                spacing: 0
                Text { text: "launch> "; font.family: sg.mono; font.pixelSize: sg.fs * 1.25; font.bold: true; color: sg.phos }
                Text {
                    id: qline
                    text: sg.eng ? sg.eng.query : ""
                    font.family: sg.mono; font.pixelSize: sg.fs * 1.25
                    color: "#ffffff"
                    width: Math.min(implicitWidth, term.width - sg.s(200))
                    elide: Text.ElideLeft
                }
                Rectangle {
                    width: sg.fs * 0.72; height: sg.fs * 1.3
                    anchors.verticalCenter: parent.verticalCenter
                    color: sg.phos
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite; running: sg.host && sg.host.overlayOpen
                        NumberAnimation { to: 1; duration: 0 }
                        PauseAnimation { duration: 480 }
                        NumberAnimation { to: 0; duration: 0 }
                        PauseAnimation { duration: 420 }
                    }
                }
            }
            Item { width: 1; height: sg.lineH * 0.5 }
            Text {
                text: sg.eng && sg.eng.query === "" ? "-- most used --" : "-- " + (sg.eng ? Math.min(sg.eng.results.length, sg.maxLines) : 0) + " found --"
                font.family: sg.mono; font.pixelSize: sg.fs * 0.8
                color: Qt.lighter(sg.dimPhos, 1.6)
                height: sg.lineH * 0.9
            }
            // results, typing themselves out
            Repeater {
                id: lines
                model: sg.eng ? sg.eng.results.slice(0, sg.maxLines) : []
                delegate: Item {
                    id: ln
                    required property var modelData
                    required property int index
                    readonly property bool sel: sg.eng.selected === index
                    readonly property bool acts: ln.sel && sg.eng.actionsOpen
                    width: term.width
                    height: sg.lineH + (ln.acts ? sg.eng.actions.length * sg.lineH * 0.9 : 0)
                    readonly property string full: (ln.sel ? "▶ " : "  ") + "[" + (sg.tags[ln.modelData.kind] || "    ") + "]  " + ln.modelData.name
                    property real rv: 1
                    Component.onCompleted: { if (!sg.host.still) { rv = 0; typeIn.start(); } }
                    SequentialAnimation {
                        id: typeIn
                        PauseAnimation { duration: sg.dur(ln.index * 28) }
                        NumberAnimation { target: ln; property: "rv"; to: 1; duration: sg.dur(220) }
                    }
                    Rectangle {
                        visible: ln.sel
                        width: parent.width; height: sg.lineH
                        color: sg.phos
                    }
                    Text {
                        id: nm
                        y: (sg.lineH - height) / 2
                        text: ln.full.substring(0, Math.ceil(ln.full.length * ln.rv))
                        font.family: sg.mono; font.pixelSize: sg.fs; font.bold: ln.sel
                        color: ln.sel ? "#050507" : sg.phos
                    }
                    Text {
                        anchors.left: nm.right; anchors.leftMargin: sg.s(18)
                        anchors.right: parent.right; anchors.rightMargin: sg.s(10)
                        y: (sg.lineH - height) / 2
                        visible: ln.rv >= 1
                        text: ln.modelData.description
                        elide: Text.ElideRight
                        font.family: sg.mono; font.pixelSize: sg.fs * 0.8
                        color: ln.sel ? Qt.alpha("#050507", 0.75) : Qt.lighter(sg.dimPhos, 1.7)
                    }
                    Column {
                        visible: ln.acts
                        y: sg.lineH
                        x: sg.fs * 2
                        Repeater {
                            model: ln.acts ? sg.eng.actions : []
                            delegate: Text {
                                required property var modelData
                                required property int index
                                readonly property bool on: sg.eng.actionIndex === index
                                height: sg.lineH * 0.9
                                text: (index === sg.eng.actions.length - 1 ? "└─ " : "├─ ") + (on ? "[" + modelData.name + "]" : " " + modelData.name)
                                font.family: sg.mono; font.pixelSize: sg.fs * 0.9; font.bold: on
                                color: on ? "#ffffff" : sg.phos
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.left: parent.left; anchors.leftMargin: sg.s(34)
            anchors.bottom: parent.bottom; anchors.bottomMargin: sg.s(22)
            text: "[↑↓] select  [↵] exec  [TAB] actions  [>] run  [?] web  [:] emoji  [ESC] off"
            font.family: sg.mono; font.pixelSize: sg.fs * 0.78
            color: Qt.lighter(sg.dimPhos, 1.6)
        }
        Text {
            anchors.centerIn: parent
            visible: sg.lt > 0
            text: "EXEC"
            font.family: sg.mono; font.pixelSize: sg.s(120); font.bold: true
            color: sg.phos
            opacity: sg.lt < 0.15 ? sg.lt / 0.15 : 1
        }
    }

    ShaderEffectSource { id: screenTex; sourceItem: tube; hideSource: true; live: true; visible: false }
    ShaderEffect {
        x: tube.x; y: tube.y; width: tube.width; height: tube.height
        property var src: screenTex
        property real time: sg.time
        property real glitch: sg.glitch
        property real flick: sg.flick
        property real power: sg.t
        property real lines: tube.height / 3
        property color tint: sg.phos
        fragmentShader: Qt.resolvedUrl("shaders/crt.frag.qsb")
    }
    // glass glare over the tube
    Rectangle {
        x: tube.x; y: tube.y; width: tube.width; height: tube.height
        radius: sg.s(18)
        opacity: 0.6 * sg.host.seg(sg.t, 0.6, 1)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha("#ffffff", 0.06) }
            GradientStop { position: 0.35; color: "transparent" }
        }
    }

    // clicks on the (hidden) lines: work out which line from the height
    MouseArea {
        x: tube.x; y: tube.y; width: tube.width; height: tube.height
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        function lineAt(my) {
            let first = lines.count > 0 ? lines.itemAt(0) : null;
            if (!first) return -1;
            let p = first.mapToItem(tube, 0, 0);
            for (let i = 0; i < lines.count; i++) {
                let it = lines.itemAt(i);
                let q = it.mapToItem(tube, 0, 0);
                if (my >= q.y && my < q.y + sg.lineH) return i;
            }
            return -1;
        }
        onPositionChanged: mouse => { if (!sg.host.pointerLive || sg.eng.actionsOpen) return; let i = lineAt(mouse.y); if (i >= 0 && i !== sg.eng.selected) sg.eng.selected = i; }
        onClicked: mouse => { let i = lineAt(mouse.y); if (i >= 0) sg.eng.activate(i); }
        onWheel: wheel => sg.eng.move(wheel.angleDelta.y > 0 ? -1 : 1)
    }
}
