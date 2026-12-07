import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import "../../reusables"
import "../../"

// bar-styles: everything the bar designs in this folder show, read from the same services the classic bar
// modules use (Compositor, Audio, Networking, Bluetooth, UPower, KeyboardLayout, MprisController, SystemTray),
// plus the actions behind them. Popups open through ShellRouter exactly like the classic modules.
Item {
    id: d
    property var bar
    visible: false

    readonly property bool vertical: bar ? bar.isVertical : false
    readonly property string position: bar ? bar.barPosition : "top"
    readonly property string output: (bar && bar.screen && bar.screen.name) ? bar.screen.name : ""
    function s(v) { return bar ? bar.s(v) : v; }

    // ── workspaces ──
    readonly property var wsSettings: (Config.rawSettings && Config.rawSettings.bar && Config.rawSettings.bar.workspaces) ? Config.rawSettings.bar.workspaces : ({})
    readonly property bool perMonitor: Compositor.supportsPerMonitorWorkspaceNumbering && d.wsSettings.perMonitorNumbering === true
    readonly property var monBlock: (d.perMonitor && d.wsSettings.monitors && d.wsSettings.monitors[d.output]) ? d.wsSettings.monitors[d.output] : null
    readonly property int blockSize: d.monBlock ? Math.max(0, Math.floor(Number(d.monBlock.count))) : 0
    readonly property int wsBase: (d.blockSize > 0 && d.monBlock && Number(d.monBlock.first) >= 1) ? Math.floor(Number(d.monBlock.first)) - 1 : 0
    readonly property int baseCount: {
        let b = Config.rawSettings && Config.rawSettings.bar ? Config.rawSettings.bar.workspaceCount : undefined;
        return b !== undefined ? Math.max(2, Math.min(10, b)) : 5;
    }
    readonly property int wsCount: {
        let rev = Compositor.workspacesRevision;
        let c = Compositor.workspaceCountFor(d.output, d.baseCount);
        if (d.blockSize > 0) c = Math.min(c, d.blockSize);
        return Math.max(2, c);
    }
    readonly property int wsActive: {
        let rev = Compositor.workspacesRevision;
        let i = Compositor.activeWorkspaceIndexFor(d.output);
        if (i < 0) return -1;
        if (d.perMonitor) i -= d.wsBase;
        return (i >= 0 && (d.blockSize === 0 || i < d.blockSize)) ? i : -1;
    }
    readonly property var wsBusy: {
        let rev = Compositor.workspacesRevision;
        let a = [];
        for (let i = 0; i < d.wsCount; i++) a.push(Compositor.isWorkspaceOccupied(d.output, (d.perMonitor ? d.wsBase : 0) + i));
        return a;
    }
    function focusWs(i) { Compositor.focusWorkspace(d.output, (d.perMonitor ? d.wsBase : 0) + i); }
    function stepWs(delta) { Compositor.stepWorkspace(d.output, delta, d.wsCount); }

    // ── clock ──
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: d.now = new Date() }
    readonly property string hh: Qt.formatDateTime(d.now, "hh")
    readonly property string mm: Qt.formatDateTime(d.now, "mm")
    readonly property string dayShort: Qt.formatDateTime(d.now, "ddd")
    readonly property string dateShort: Qt.formatDateTime(d.now, "d MMM")

    // ── audio ──
    readonly property var sink: Audio.defaultSink
    readonly property int volume: (d.sink && d.sink.audio) ? Math.round(d.sink.audio.volume * 100) : 0
    readonly property bool muted: (d.sink && d.sink.audio) ? d.sink.audio.muted : false
    readonly property string volIcon: d.muted ? "󰝟" : d.volume > 66 ? "󰕾" : d.volume > 33 ? "󰖀" : "󰕿"
    function toggleMute() { Audio.toggleMute(d.sink); }
    function nudgeVolume(step) { Audio.setVolume(d.sink, Math.max(0, Math.min(100, d.volume + step))); }

    // ── network / bluetooth (polled: these models change shape a lot, a 3 s look is plenty for an icon) ──
    property string netIcon: "󰤮"
    property string netName: ""
    property bool netUp: false
    property string btIcon: "󰂲"
    property bool btOn: false
    property int btCount: 0
    function list(m) {
        if (!m) return [];
        let v = m.values || m, out = [];
        let n = v.length !== undefined ? v.length : (v.count || 0);
        for (let i = 0; i < n; i++) { let x = v[i] !== undefined ? v[i] : (v.get ? v.get(i) : null); if (x) out.push(x); }
        return out;
    }
    function pollNet() {
        let eth = null, wifi = null;
        for (let dev of d.list(Networking.devices)) {
            if (dev.type === DeviceType.Wifi) { if (!wifi) wifi = dev; }
            else if (dev.connected && !eth) eth = dev;
        }
        if (eth) { d.netIcon = "󰈀"; d.netName = "Ethernet"; d.netUp = true; }
        else {
            let net = null;
            if (wifi && Networking.wifiEnabled) for (let n of d.list(wifi.networks)) if (n.connected) { net = n; break; }
            if (net) {
                let sig = net.signalStrength !== undefined ? Math.round(net.signalStrength * (net.signalStrength <= 1 ? 100 : 1)) : 100;
                d.netIcon = sig >= 75 ? "󰤨" : sig >= 50 ? "󰤥" : sig >= 25 ? "󰤢" : "󰤟";
                d.netName = net.name || net.ssid || "Wi-Fi"; d.netUp = true;
            } else { d.netIcon = Networking.wifiEnabled ? "󰤯" : "󰤮"; d.netName = "Offline"; d.netUp = false; }
        }
        let ad = Bluetooth.defaultAdapter;
        d.btOn = !!(ad && ad.enabled);
        d.btCount = d.btOn ? d.list(ad.devices).filter(x => x.connected).length : 0;
        d.btIcon = !d.btOn ? "󰂲" : d.btCount > 0 ? "󰂱" : "󰂯";
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: d.pollNet() }

    // ── battery (only shown on a laptop battery) ──
    readonly property var batDev: UPower.displayDevice
    readonly property bool hasBattery: !!(d.batDev && d.batDev.ready && d.batDev.isLaptopBattery)
    readonly property int battery: d.hasBattery ? Math.round(d.batDev.percentage * (d.batDev.percentage <= 1 ? 100 : 1)) : 0
    readonly property bool charging: d.hasBattery && (d.batDev.state === UPowerDeviceState.Charging || d.batDev.state === UPowerDeviceState.FullyCharged)
    readonly property string batIcon: d.charging ? "󰂄" : ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"][Math.min(10, Math.floor(d.battery / 10))]

    // ── keyboard layout ──
    readonly property string kb: {
        let l = KeyboardLayout.ready ? String(KeyboardLayout.layout || "") : "";
        let m = l.match(/\(([A-Z]{2})\)/);
        return m ? m[1] : l.substring(0, 2).toUpperCase();
    }
    function nextKb() { KeyboardLayout.switchNext(); }

    // ── music ──
    readonly property var player: MprisController.activePlayer
    readonly property bool hasPlayer: MprisController.hasActivePlayer
    readonly property bool playing: MprisController.isPlaying
    readonly property string track: MprisController.trackTitle || ""
    readonly property string artist: MprisController.trackArtist || ""
    readonly property string art: MprisController.artUrl || MprisController.currentArtUrl || ""
    readonly property real progress: (d.player && d.player.length > 0) ? Math.max(0, Math.min(1, MprisController.livePosition / d.player.length)) : 0
    function playPause() { if (d.player && d.player.canTogglePlaying) d.player.togglePlaying(); }

    // ── tray ──
    readonly property var trayItems: SystemTray.items ? (SystemTray.items.values || SystemTray.items) : []
    function trayClick(item, anchorItem, button) {
        if (!item) return;
        if (button === Qt.LeftButton && !(item.onlyMenu || item.isMenuOnly)) { item.activate(); return; }
        if (button === Qt.MiddleButton) { item.secondaryActivate(); return; }
        if (!item.menu) { item.activate(); return; }
        let pt = d.anchorFor(anchorItem);
        let id = item.id !== undefined && String(item.id).length ? String(item.id) : String(item);
        TrayMenuController.toggle(id, d.bar.screen, pt.x, pt.y, d.vertical && d.position === "right", !d.vertical && d.position === "bottom", d.vertical, 0, d.vertical ? d.bar.height : d.bar.width);
    }

    // ── panels ──
    function open(id, arg) { ShellRouter.toggle(id, arg !== undefined ? arg : ""); }
    function anchorFor(item) {
        let p = item.mapToItem(null, 0, 0);
        if (d.vertical) return Qt.point(d.position === "right" ? p.x : p.x + item.width, p.y + item.height / 2);
        return Qt.point(p.x + item.width / 2, d.position === "bottom" ? p.y : p.y + item.height);
    }
}
