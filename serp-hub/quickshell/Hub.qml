import QtQuick
import Quickshell
import Quickshell.Io

// The Super-key menu. Items come from ~/.config/serp-hub/menu.json, or $SERP_HUB_MENU if set (re-read every
// time the menu opens). This file is the menu's logic (items, keys, the power page, click-twice-to-confirm);
// how it looks is one of the files in looks/:
//   grid (the original tile grid) · ring · strip · sidebar
// In Serpantinum the look is chosen in Settings > Launcher > Super menu (look.hub_style in
// ~/.config/serp-settings/hypr.ini). Other sessions always get the grid. A look that fails to load falls back
// to the grid, so the menu always opens.
Item {
    id: hub

    property var theme
    property bool active: false

    signal requestClose
    signal openDisplay
    signal playTiles

    // ---- which look ----
    readonly property bool inSerpantinum: Quickshell.env("DESKTOP_SESSION") === "serpantinum"
    readonly property var looks: ({ grid: "GridLook.qml", ring: "RingLook.qml", strip: "StripLook.qml", sidebar: "SidebarLook.qml", deck: "DeckLook.qml", bento: "BentoLook.qml" })
    property string lookName: "grid"
    property string anim: "full"          // full | calm | off
    property bool wasd: true              // W A S D move like the arrow keys (look.nav_wasd)
    readonly property string hint: (hub.wasd ? "WASD or arrows" : "Arrows") + " choose  ·  Enter opens  ·  1–9 jump  ·  Esc closes"
    readonly property string hintShort: (hub.wasd ? "WASD" : "Arrows") + " · Enter · 1–9 · Esc"
    readonly property string powerHint: "Press twice to confirm  ·  " + (hub.wasd ? "Q or Backspace" : "Backspace") + " goes back"
    // the arrow key a key press stands for: arrows themselves, or W A S D when that's on
    function dirKey(event) {
        const k = event.key;
        if (hub.wasd && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            if (k === Qt.Key_W) return Qt.Key_Up;
            if (k === Qt.Key_A) return Qt.Key_Left;
            if (k === Qt.Key_S) return Qt.Key_Down;
            if (k === Qt.Key_D) return Qt.Key_Right;
        }
        return k;
    }
    property bool failed: false
    property bool finish: true        // look.finish: refined edges (true) or the original flat ones
    readonly property string lookFile: (!hub.failed && hub.looks[hub.lookName]) ? hub.looks[hub.lookName] : "GridLook.qml"
    function dur(ms) { return hub.anim === "off" ? 0 : (hub.anim === "calm" ? ms * 1.6 : ms); }

    FileView {
        id: lookIni
        path: hub.inSerpantinum ? Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let t = String(lookIni.text() || "");
            let g = (k, d) => { let m = t.match(new RegExp("^look\\." + k + "=(.*)$", "m")); return m ? m[1].trim() : d; };
            let n = g("hub_style", "grid");
            hub.anim = g("hub_anim", "full");
            hub.finish = g("finish", "refined") !== "original";
            hub.wasd = g("nav_wasd", "true") !== "false";
            if (n !== hub.lookName) { hub.failed = false; hub.lookName = n; }
        }
    }

    // ---- the menu itself ----
    property string mode: "main"      // "main" or "power"
    property int sel: 0
    property int confirmIdx: -1
    property var items: defaultItems()
    readonly property var tileList: mode === "power" ? powerItems : items
    readonly property int keyCols: lookLoader.item && lookLoader.item.keyCols ? lookLoader.item.keyCols : 4

    readonly property var powerItems: [
        { icon: "", label: "Sleep", cmd: "systemctl suspend", confirm: true },
        { icon: "", label: "Restart", cmd: "systemctl reboot", confirm: true },
        { icon: "", label: "Shut down", cmd: "systemctl poweroff", confirm: true },
        { icon: "", label: "Log out", cmd: "hyprctl dispatch 'hl.dsp.exit()'", confirm: true },
        { icon: "", label: "Back", action: "back" }
    ]

    function defaultItems() {
        return [
            { icon: "", label: "Apps", cmd: "serpantinum msg toggle launcher", check: true },
            { icon: "", label: "Display", action: "display" },
            { icon: "", label: "Wallpapers", cmd: "serpantinum msg toggle wallpaper", check: true },
            { icon: "", label: "Settings", cmd: "serpantinum settings", check: true },
            { icon: "", label: "Terminal", cmd: "kitty" },
            { icon: "", label: "Files", cmd: "command -v nautilus >/dev/null && exec nautilus || exec dolphin" },
            { icon: "", label: "Browser", cmd: "command -v firefox >/dev/null && exec firefox || exec xdg-open https://" },
            { icon: "", label: "Screenshot", cmd: "sleep 0.3; grim -g \"$(slurp)\" - | wl-copy && notify-send 'Screenshot' 'Copied to clipboard'" },
            { icon: "", label: "Music", cmd: "serpantinum msg toggle music", check: true },
            { icon: "", label: "Lock", cmd: "loginctl lock-session" },
            { icon: "", label: "Reload shell", cmd: "serpantinum reload", check: true },
            { icon: "", label: "Power", action: "power" }
        ];
    }

    // hover only picks an item once the mouse has really moved, not when items slide under a still pointer
    property bool pointerLive: false
    property point pointerStart: Qt.point(-1, -1)
    HoverHandler {
        onPointChanged: {
            let p = point.position;
            if (hub.pointerStart.x < 0) { hub.pointerStart = p; return; }
            if (!hub.pointerLive && Math.abs(p.x - hub.pointerStart.x) + Math.abs(p.y - hub.pointerStart.y) > 6) hub.pointerLive = true;
        }
    }
    function hover(i) { if (hub.pointerLive) hub.sel = i; }

    function reset() {
        pointerLive = false;
        pointerStart = Qt.point(-1, -1);
        mode = "main";
        sel = 0;
        confirmIdx = -1;
        menuReader.running = true;
        playTiles();
    }

    function activate(i) {
        const it = tileList[i];
        if (!it)
            return;
        if (it.action === "display") {
            openDisplay();
            return;
        }
        if (it.action === "power") {
            mode = "power";
            sel = 0;
            confirmIdx = -1;
            playTiles();
            return;
        }
        if (it.action === "back") {
            mode = "main";
            sel = 0;
            confirmIdx = -1;
            playTiles();
            return;
        }
        if (!it.cmd)
            return;
        if (it.confirm && confirmIdx !== i) {
            confirmIdx = i;
            confirmReset.restart();
            return;
        }
        confirmIdx = -1;
        requestClose();
        if (it.check) {
            // If the command fails, say so instead of silently doing nothing.
            Quickshell.execDetached(["sh", "-c",
                it.cmd + " || notify-send 'Super menu' \"$1 didn't open. You can change what it runs in ~/.config/serp-hub/menu.json\"",
                "sh", it.label || "That item"]);
        } else {
            Quickshell.execDetached(["sh", "-c", it.cmd]);
        }
    }

    function handleKey(event) {
        const n = tileList.length;
        if (n === 0)
            return;
        const key = dirKey(event);
        const before = sel;
        if (key === Qt.Key_Right || key === Qt.Key_Tab) {
            sel = (sel + 1) % n;
        } else if (key === Qt.Key_Left || key === Qt.Key_Backtab) {
            sel = (sel - 1 + n) % n;
        } else if (key === Qt.Key_Down) {
            sel = keyCols >= n ? (sel + 1) % n : (sel + keyCols < n ? sel + keyCols : sel % keyCols);
        } else if (key === Qt.Key_Up) {
            sel = keyCols >= n ? (sel - 1 + n) % n : (sel - keyCols >= 0 ? sel - keyCols : Math.min(n - 1, sel + keyCols * Math.floor((n - 1 - sel) / keyCols)));
        } else if (key === Qt.Key_Home) {
            sel = 0;
        } else if (key === Qt.Key_End) {
            sel = n - 1;
        } else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space || (hub.wasd && key === Qt.Key_E)) {
            activate(sel);
        } else if (key >= Qt.Key_1 && key <= Qt.Key_9 && key - Qt.Key_1 < n) {
            sel = key - Qt.Key_1;
            activate(sel);
        } else if ((key === Qt.Key_Backspace || (hub.wasd && key === Qt.Key_Q)) && mode === "power") {
            mode = "main";
            sel = 0;
            playTiles();
        } else {
            return;
        }
        if (sel !== before) {
            pointerLive = false;          // the keyboard has it now; a still pointer mustn't steal it back
            pointerStart = Qt.point(-1, -1);
            if (confirmIdx !== sel) confirmIdx = -1;
        }
        event.accepted = true;
    }

    Timer {
        id: confirmReset
        interval: 3000
        onTriggered: hub.confirmIdx = -1
    }

    Process {
        id: menuReader
        command: ["sh", "-c", "cat \"${SERP_HUB_MENU:-$HOME/.config/serp-hub/menu.json}\" 2>/dev/null"]
        stdout: StdioCollector {
            id: menuOut
            onStreamFinished: {
                try {
                    const j = JSON.parse(menuOut.text);
                    const arr = Array.isArray(j) ? j : j.items;
                    if (Array.isArray(arr) && arr.length > 0)
                        hub.items = arr;
                } catch (e) {
                    hub.items = hub.defaultItems();
                }
            }
        }
    }

    // ---- the look ----
    Loader {
        id: lookLoader
        anchors.fill: parent
        function load() { lookLoader.setSource(Qt.resolvedUrl("looks/" + hub.lookFile), { hub: hub, theme: hub.theme }); }
        Component.onCompleted: load()
        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("serp-hub: looks/" + hub.lookFile + " failed to load, using the grid");
                Qt.callLater(() => { hub.failed = true; });
            }
        }
    }
    onLookFileChanged: lookLoader.load()
}
