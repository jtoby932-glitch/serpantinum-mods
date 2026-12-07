// Alt+Tab window switcher for Serpantinum.
// Hold Alt, tap Tab (Shift+Tab, A/D or the arrows go the other way), let go of Alt to switch.
// Esc cancels, Enter or a click picks. Windows come most-recently-used first, as live thumbnails.
//   qs -c serp-hub ipc call switcher next | prev | release | cancel
// Hyprland binds (serpantinum-user.lua): ALT+Tab -> next, ALT+SHIFT+Tab -> prev, ALT_L released -> release.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: sw

    required property var theme
    property bool open: false
    property var wins: []
    property int sel: 0
    property int pending: 1
    property bool wasd: true

    function pickScreen() {
        const fm = Hyprland.focusedMonitor;
        const name = fm ? fm.name : "";
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++)
            if (screens[i].name === name) return screens[i];
        return screens.length > 0 ? screens[0] : null;
    }

    // most-recently-used window addresses ("0x..."), kept from Hyprland's focus events so the order
    // is ready the instant Alt+Tab is pressed (a refresh at that moment arrives too late)
    property var mru: []
    function touch(addr) {
        if (!addr) return;
        if (addr.indexOf("0x") !== 0) addr = "0x" + addr;
        const m = sw.mru.filter(a => a !== addr);
        m.unshift(addr);
        sw.mru = m.slice(0, 64);
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event && event.name === "activewindowv2") sw.touch(event.data.trim());
        }
    }
    // seed the order once from Hyprland's own focus history
    Component.onCompleted: { Hyprland.refreshToplevels(); seed.running = true; }
    Process {
        id: seed
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const c = JSON.parse(text).filter(x => typeof x.focusHistoryID === "number" && x.focusHistoryID >= 0);
                    c.sort((a, b) => b.focusHistoryID - a.focusHistoryID);
                    for (let i = 0; i < c.length; i++) sw.touch(c[i].address);
                } catch (e) {}
            }
        }
    }

    function collect() {
        const out = [];
        const tl = Hyprland.toplevels.values;
        for (let i = 0; i < tl.length; i++) {
            const t = tl[i];
            const o = t.lastIpcObject || {};
            const ws = t.workspace ? t.workspace.name : (o.workspace ? o.workspace.name : "");
            if (String(ws).indexOf("special") === 0) continue;          // drop-down terminal and other scratchpads
            if (o.mapped === false || o.hidden === true) continue;
            out.push({
                t: t,
                addr: o.address || ("0x" + t.address),
                cls: o.class || o.initialClass || "",
                title: t.title || o.title || "",
                ws: String(ws),
                hist: (typeof o.focusHistoryID === "number") ? o.focusHistoryID : 99,
                w: (o.size && o.size[0]) ? o.size[0] : 16,
                h: (o.size && o.size[1]) ? o.size[1] : 10
            });
        }
        const rank = (w) => { const i = sw.mru.indexOf(w.addr); return i < 0 ? 1000 + w.hist : i; };
        out.sort((a, b) => rank(a) - rank(b));
        return out;
    }

    function step(d) {
        if (!sw.open) { sw.show(d); return; }
        if (sw.wins.length > 0)
            sw.sel = (sw.sel + d + sw.wins.length) % sw.wins.length;
    }

    // the strip only becomes visible after 90 ms: a quick Alt+Tab switches without a flash
    property bool shown: false
    Timer { id: revealDelay; interval: 90; onTriggered: sw.shown = sw.open }

    function show(d) {
        const list = sw.collect();
        if (list.length === 0) return;
        sw.wins = list;
        sw.sel = list.length > 1 ? (d > 0 ? 1 : list.length - 1) : 0;
        const s = sw.pickScreen();
        if (s) win.screen = s;
        sw.shown = false;
        sw.open = true;
        revealDelay.restart();
        altWatch.running = true;
        catcher.forceActiveFocus();
        Hyprland.refreshToplevels();       // fresh sizes for the thumbnails
    }

    function commit() {
        if (!sw.open) return;
        const w = sw.wins[sw.sel];
        sw.close();
        // focus once the switcher has handed the keyboard back, or Hyprland can ignore the change
        if (w) { focusLater.addr = w.addr; focusLater.restart(); }
    }
    function cancel() { sw.close(); }
    Timer {
        id: focusLater
        property string addr: ""
        interval: 50
        onTriggered: Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + addr + "\" })"])
    }
    function close() { sw.open = false; sw.shown = false; revealDelay.stop(); altWatch.running = false; }

    // reports the moment Alt is up (kernel key state; see ~/.local/bin/serp-switcher-alt)
    Process {
        id: altWatch
        command: [Quickshell.env("HOME") + "/.local/bin/serp-switcher-alt"]
        stdout: SplitParser { onRead: (line) => { if (line.trim() === "up") sw.commit(); } }
    }

    onOpenChanged: if (!open) closing.restart()
    onSelChanged: if (open) strip.positionViewAtIndex(sel, ListView.Contain)
    Timer { id: closing; interval: 180 }

    IpcHandler {
        target: "switcher"
        function next(): void { sw.step(1); }
        function prev(): void { sw.step(-1); }
        function release(): void { sw.commit(); }
        function cancel(): void { sw.cancel(); }
    }

    PanelWindow {
        id: win
        visible: sw.open || closing.running
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "serp-switcher"
        WlrLayershell.keyboardFocus: sw.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property int n: Math.max(1, sw.wins.length)
        readonly property real cardW: Math.round(Math.max(170, Math.min(300, (width - 160) / Math.min(n, 7) - 16)))
        readonly property real cardH: Math.round(cardW * 0.625)

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: sw.shown ? 0.3 : 0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; onClicked: sw.cancel() }
        }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, strip.contentWidth + 48)
            height: strip.height + 40
            radius: 24
            color: Qt.alpha(sw.theme.bg, 0.93)
            border.width: 1
            border.color: Qt.alpha(sw.theme.accent, 0.24)
            opacity: sw.shown ? 1 : 0
            scale: sw.shown ? 1 : 0.965
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            // glass catching the light along the top edge
            Rectangle {
                x: 28; y: 1; width: parent.width - 56; height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.12) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            ListView {
                id: strip
                anchors.centerIn: parent
                width: Math.min(contentWidth, panel.parent.width - 128)
                height: win.cardH + 58
                orientation: ListView.Horizontal
                spacing: 16
                interactive: false
                model: sw.open || closing.running ? sw.wins : []
                // the ring lives in each card (a ListView highlight loses its place when the model is replaced)
                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool cur: index === sw.sel
                    width: win.cardW
                    height: strip.height

                    Rectangle {
                        id: frame
                        width: win.cardW; height: win.cardH
                        radius: 14
                        color: sw.theme.surface
                        clip: true
                        scale: card.cur ? 1.0 : 0.93
                        opacity: card.cur ? 1.0 : 0.66
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                        Behavior on opacity { NumberAnimation { duration: 180 } }

                        // the app's initial while the capture arrives (or if it can't)
                        Text {
                            anchors.centerIn: parent
                            visible: !shot.hasContent
                            text: (card.modelData.cls || "?").charAt(0).toUpperCase()
                            color: Qt.alpha(sw.theme.accent, 0.7)
                            font.pixelSize: win.cardH * 0.36
                            font.weight: Font.Black
                        }

                        ScreencopyView {
                            id: shot
                            readonly property real fit: Math.min(frame.width / card.modelData.w, frame.height / card.modelData.h)
                            anchors.centerIn: parent
                            width: Math.round(card.modelData.w * fit)
                            height: Math.round(card.modelData.h * fit)
                            captureSource: (sw.open && card.modelData.t) ? card.modelData.t.wayland : null
                            live: false
                            paintCursor: false
                        }
                    }

                    Rectangle {      // selection ring
                        x: -5; y: -5
                        width: win.cardW + 10; height: win.cardH + 10
                        radius: 19
                        color: "transparent"
                        border.width: 2
                        border.color: sw.theme.accent
                        opacity: card.cur ? 1 : 0
                        scale: card.cur ? 1 : 0.94
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                    }

                    Column {
                        anchors.top: frame.bottom
                        anchors.topMargin: 12
                        anchors.horizontalCenter: frame.horizontalCenter
                        width: win.cardW - 8
                        spacing: 3
                        opacity: card.cur ? 1 : 0.55
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: card.modelData.title || card.modelData.cls
                            color: sw.theme.text
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: (card.modelData.cls || "window").toUpperCase() + "   ·   WORKSPACE " + card.modelData.ws
                            color: card.cur ? sw.theme.accent : sw.theme.subtext
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            font.letterSpacing: 1.6
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // a pointer that was already resting here when the switcher opened must not steal the
                        // selection: only real movement counts
                        property point first
                        onEntered: first = Qt.point(mouseX, mouseY)
                        onPositionChanged: (m) => {
                            if (Math.abs(m.x - first.x) + Math.abs(m.y - first.y) > 6) sw.sel = card.index;
                        }
                        onClicked: { sw.sel = card.index; sw.commit(); }
                    }
                }
            }
        }

        Item {
            id: catcher
            anchors.fill: parent
            focus: true
            Keys.onPressed: (event) => {
                const k = event.key;
                if (k === Qt.Key_Escape) sw.cancel();
                else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) sw.commit();
                else if (k === Qt.Key_Tab || k === Qt.Key_Right || (sw.wasd && k === Qt.Key_D)) sw.step(1);
                else if (k === Qt.Key_Backtab || k === Qt.Key_Left || (sw.wasd && k === Qt.Key_A)) sw.step(-1);
                else return;
                event.accepted = true;
            }
            Keys.onReleased: (event) => {
                if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr) {
                    sw.commit();
                    event.accepted = true;
                }
            }
        }
    }
}
