import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../"

// island: a small live shape at the top of the screen that grows to show what just happened (a notification,
// a new track, the volume, a workspace change) and shrinks back. Hover it for music controls or the date.
// look.island_style in ~/.config/serp-settings/hypr.ini: off | pill | notch | orb | halo | split | drawer (Settings > Island);
// look.island_motion: smooth (eased curves, the default) | spring (the old bouncy springs).
// look.island_dash: resting the pointer on it opens a dashboard of tiles (IslandDash.qml), laid out by look.island_dash_layout,
// _cols and _cell. look.island_surface: auto (each style's own) | solid | tinted | glass | clear (glass and clear are
// blurred behind by a Hyprland layer rule in serpantinum-user.lua).
// look.island_notifs / _music / _volume / _workspaces turn single events off.
//
// Live activities (Settings > Island > Live activities): things that last stay on the island while they run:
// a timer or Pomodoro (look.island_timer), screen recording and sharing (_rec), calls and the mic in use (_calls),
// downloads (_downloads) and the game you are playing (_games). ~/.local/bin/serp-island-feed watches for them;
// the timer is driven from here, through `serp-island` (IPC target "island") or the Settings page.
Scope {
    id: root
    property string style: "off"
    property bool smooth: true                // look.island_motion: smooth | spring
    // look.island_speed: snappy | quick (default) | relaxed (the 2026-12-08 timings). Hover-to-dashboard wait, resize time,
    // and how long new content waits / takes to fade in.
    property string speed: "quick"
    readonly property var tm: speed === "snappy" ? { delay: 50, size: 260, pause: 30, fade: 150, dpause: 60, dfade: 170 }
                            : speed === "relaxed" ? { delay: 260, size: 480, pause: 120, fade: 260, dpause: 160, dfade: 300 }
                            : { delay: 110, size: 340, pause: 60, fade: 200, dpause: 100, dfade: 220 }
    property bool dash: true                  // look.island_dash: hover opens the dashboard
    property string dashLayout: "media:large,calendar:large,clock:small,weather:small,stats:small,user:small"
    property int dashCols: 4
    property string dashCell: "normal"
    property string surface: "auto"           // look.island_surface
    // the body colour for a surface; "auto" keeps each style's own
    function bodyColour(st) {
        if (root.surface === "solid") return ThemeBackend.base;
        if (root.surface === "tinted") return Qt.tint(Qt.alpha(ThemeBackend.crust, 0.92), Qt.alpha(ThemeBackend.mauve, 0.12));
        if (root.surface === "glass") return Qt.alpha(ThemeBackend.base, 0.55);
        if (root.surface === "clear") return Qt.alpha(ThemeBackend.base, 0.3);
        return st === "drawer" ? ThemeBackend.base : st === "notch" ? Qt.alpha(ThemeBackend.base, 0.97) : st === "halo" ? Qt.alpha(ThemeBackend.crust, 0.9) : Qt.alpha(ThemeBackend.crust, 0.96);
    }
    // drawer and notch hang from the top edge
    readonly property bool flush: root.style === "notch" || root.style === "drawer"
    property bool showNotifs: true
    property bool showMusic: true
    property bool showVolume: true
    property bool showWs: true
    property bool actTimer: true
    property bool actRec: true
    property bool actDl: true
    property bool actCalls: true
    property bool actGames: true
    property int pomoFocus: 25
    property int pomoBreak: 5
    property int pomoLong: 15
    property int pomoRounds: 4
    property bool timerSound: true
    readonly property string home: Quickshell.env("HOME")

    FileView {
        path: root.home + "/.config/serp-settings/hypr.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let t = text();
            let get = (k, d) => { let m = t.match(new RegExp("^look\\." + k + "=(.*)$", "m")); return m ? m[1].trim() : d; };
            let num = (k, d) => { let v = parseInt(get(k, String(d))); return isNaN(v) ? d : v; };
            let st = get("island_style", "off");
            root.style = ["pill", "notch", "orb", "halo", "split", "drawer"].indexOf(st) >= 0 ? st : "off";
            root.smooth = get("island_motion", "smooth") !== "spring";
            let spd = get("island_speed", "quick");
            root.speed = ["snappy", "quick", "relaxed"].indexOf(spd) >= 0 ? spd : "quick";
            root.dash = get("island_dash", "true") !== "false";
            root.dashLayout = get("island_dash_layout", "media:large,calendar:large,clock:small,weather:small,stats:small,user:small");
            root.dashCols = Math.max(3, Math.min(6, num("island_dash_cols", 4)));
            let dc = get("island_dash_cell", "normal");
            root.dashCell = ["compact", "normal", "large"].indexOf(dc) >= 0 ? dc : "normal";
            let sf = get("island_surface", "auto");
            root.surface = ["auto", "solid", "tinted", "glass", "clear"].indexOf(sf) >= 0 ? sf : "auto";
            root.showNotifs = get("island_notifs", "true") !== "false";
            root.showMusic = get("island_music", "true") !== "false";
            root.showVolume = get("island_volume", "true") !== "false";
            root.showWs = get("island_workspaces", "true") !== "false";
            root.actTimer = get("island_timer", "true") !== "false";
            root.actRec = get("island_rec", "true") !== "false";
            root.actDl = get("island_downloads", "true") !== "false";
            root.actCalls = get("island_calls", "true") !== "false";
            root.actGames = get("island_games", "true") !== "false";
            root.pomoFocus = num("island_pomo_focus", 25);
            root.pomoBreak = num("island_pomo_break", 5);
            root.pomoLong = num("island_pomo_long", 15);
            root.pomoRounds = num("island_pomo_rounds", 4);
            root.timerSound = get("island_timer_sound", "true") !== "false";
            root.deepMinutes = Math.max(5, parseInt(get("island_deep_min", "50")) || 50);
        }
    }

    // ── helpers ──
    function fmtDur(s) {
        s = Math.max(0, Math.floor(s));
        let h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), x = s % 60;
        let p = n => (n < 10 ? "0" : "") + n;
        return h > 0 ? h + ":" + p(m) + ":" + p(x) : m + ":" + p(x);
    }
    function fmtBytes(b) {
        if (b >= 1073741824) return (b / 1073741824).toFixed(1) + " GB";
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB";
        if (b >= 1024) return Math.round(b / 1024) + " KB";
        return b + " B";
    }
    function tone(t) {
        return t === "red" ? ThemeBackend.red : t === "green" ? ThemeBackend.green : t === "dim" ? ThemeBackend.overlay1 : ThemeBackend.mauve;
    }

    // a one-off event for the windows: { kind, icon, tone, title, sub, buttons: [{ label, action }], ms, prio }
    signal event(var a)

    // ── timer and Pomodoro ──
    property real nowMs: Date.now()
    property string timerKind: ""        // "" | timer | focus | break | long
    property int timerTotal: 0           // seconds
    property real timerEnd: 0            // epoch ms while running
    property int timerHeld: -1           // seconds left while paused; -1 while running
    property int pomoRound: 1
    readonly property int timerLeft: root.timerKind === "" ? 0 : (root.timerHeld >= 0 ? root.timerHeld : Math.max(0, Math.ceil((root.timerEnd - root.nowMs) / 1000)))
    readonly property bool anyFeed: root.feed.rec.length > 0 || root.feed.share || root.feed.mic !== null || root.feed.dl.length > 0 || root.feed.game !== null
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: root.timerKind !== "" || (root.style !== "off" && root.anyFeed)   // timers run even with the island hidden
        onTriggered: { root.nowMs = Date.now(); root.checkTimer(); }
    }

    function startTimer(min) {
        root.nowMs = Date.now();
        root.timerKind = "timer"; root.timerTotal = Math.max(1, Math.round(min * 60));
        root.timerEnd = Date.now() + root.timerTotal * 1000; root.timerHeld = -1;
        root.saveTimer();
    }
    function startPhase(kind, round) {
        let min = kind === "focus" ? root.pomoFocus : kind === "break" ? root.pomoBreak : root.pomoLong;
        root.nowMs = Date.now();
        root.timerKind = kind; root.pomoRound = round; root.timerTotal = min * 60;
        root.timerEnd = Date.now() + root.timerTotal * 1000; root.timerHeld = -1;
        root.saveTimer();
    }
    function startPomodoro() { root.startPhase("focus", 1); }

    // ── Deep focus: a timed session that silences notifications and dims the windows you are not using.
    // Everything is put back when it ends, however it ends (time up, Stop, Super+Z again, a new timer).
    property int deepMinutes: 50
    property bool deepPrevDnd: false
    property int deepPending: 0
    readonly property bool deepOn: root.timerKind === "deep"
    onDeepOnChanged: root.deepOn ? root.deepEnter() : root.deepLeave()
    function startDeep(min) {
        root.deepPending = min > 0 ? min : root.deepMinutes;
        if (root.deepOn) { root.beginDeep(); return; }
        dndProbe.running = true;          // remember whether Do Not Disturb was already on
    }
    function toggleDeep() { if (root.deepOn) root.stop(); else root.startDeep(0); }
    function beginDeep() {
        root.nowMs = Date.now();
        root.timerKind = "deep"; root.timerTotal = Math.max(60, Math.round(root.deepPending * 60));
        root.timerEnd = Date.now() + root.timerTotal * 1000; root.timerHeld = -1;
        root.saveTimer();
    }
    function deepEnter() {
        Quickshell.execDetached(["serpantinum", "set", "notifications", "dnd", "on"]);
        Quickshell.execDetached(["hyprctl", "eval", "hl.config({ decoration = { dim_inactive = true, dim_strength = 0.28 } })"]);
    }
    function deepLeave() {
        if (!root.deepPrevDnd) Quickshell.execDetached(["serpantinum", "set", "notifications", "dnd", "off"]);
        Quickshell.execDetached(["hyprctl", "eval", "hl.config({ decoration = { dim_inactive = false, dim_strength = 0.5 } })"]);
    }
    // island hidden: say it with a normal notification, once Do Not Disturb is off again
    Timer {
        id: deepDoneNote
        property int mins: 0
        interval: 900
        onTriggered: Quickshell.execDetached(["notify-send", "-a", "Serpantinum", "-i", "alarm-symbolic",
            "Focus session complete", mins + (mins === 1 ? " minute" : " minutes") + " of deep focus. Notifications are back on."])
    }
    Process {
        id: dndProbe
        command: ["serpantinum", "info", "notifications"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.deepPrevDnd = !!JSON.parse(text).dnd; } catch (e) { root.deepPrevDnd = false; }
                root.beginDeep();
            }
        }
    }
    function pause() { if (root.timerKind !== "" && root.timerHeld < 0) { root.timerHeld = root.timerLeft; root.saveTimer(); } }
    function resume() { if (root.timerKind !== "" && root.timerHeld >= 0) { root.nowMs = Date.now(); root.timerEnd = Date.now() + root.timerHeld * 1000; root.timerHeld = -1; root.saveTimer(); } }
    function togglePause() { if (root.timerHeld >= 0) root.resume(); else root.pause(); }
    function stop() { root.timerKind = ""; root.timerHeld = -1; root.saveTimer(); }
    function addMin(m) {
        if (root.timerKind === "") { root.startTimer(m); return; }
        if (root.timerHeld >= 0) root.timerHeld += m * 60; else root.timerEnd += m * 60000;
        root.timerTotal += m * 60;
        root.saveTimer();
    }
    function nextPhase() {
        if (root.timerKind === "focus") root.startPhase(root.pomoRound >= root.pomoRounds ? "long" : "break", root.pomoRound);
        else if (root.timerKind === "break") root.startPhase("focus", root.pomoRound + 1);
        else root.startPhase("focus", 1);
    }
    function skip() { if (root.timerKind === "timer" || root.timerKind === "deep") root.stop(); else if (root.timerKind !== "") root.nextPhase(); }
    function checkTimer() {
        if (root.timerKind === "" || root.timerHeld >= 0 || root.timerEnd > root.nowMs) return;
        let k = root.timerKind, total = root.timerTotal;
        if (root.timerSound) Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/complete.oga"]);
        if (k === "deep") {
            root.stop();
            let dm = Math.round(total / 60);
            if (root.style === "off") { deepDoneNote.mins = dm; deepDoneNote.restart(); return; }
            root.event({ kind: "timerdone", icon: "󰄬", tone: "accent", title: "Focus session complete",
                         sub: dm + (dm === 1 ? " minute" : " minutes") + " of deep focus · notifications are back on",
                         buttons: [{ label: "+10 min", action: "deep10" }, { label: "Done", action: "dismiss" }], ms: 20000, prio: 4 });
            return;
        }
        if (k === "timer") {
            root.stop();
            let mins = Math.round(total / 60);
            root.event({ kind: "timerdone", icon: "󰀠", tone: "accent", title: "Time's up",
                         sub: mins >= 1 ? "Your " + mins + " minute timer has finished" : "Your timer has finished",
                         buttons: [{ label: "+5 min", action: "add5" }, { label: "OK", action: "dismiss" }], ms: 20000, prio: 4 });
            return;
        }
        root.nextPhase();
        if (k === "focus")
            root.event({ kind: "timerdone", icon: "󰅶", tone: "accent", title: root.timerKind === "long" ? "Long break" : "Break time",
                         sub: "Focus round done · " + Math.round(root.timerTotal / 60) + " minutes off",
                         buttons: [{ label: "Skip break", action: "skip" }, { label: "Stop", action: "stop" }], ms: 12000, prio: 4 });
        else
            root.event({ kind: "timerdone", icon: "󰔟", tone: "accent", title: "Back to it",
                         sub: "Focus round " + root.pomoRound + " of " + root.pomoRounds + " · " + root.pomoFocus + " minutes",
                         buttons: [{ label: "Stop", action: "stop" }], ms: 12000, prio: 4 });
    }

    // kept across shell reloads
    property bool restored: false
    FileView {
        id: timerFile
        path: root.home + "/.cache/serp-settings/island-timer.json"
        onLoaded: {
            if (root.restored) return;
            root.restored = true;
            try {
                let o = JSON.parse(text());
                if (!o.kind) return;
                root.timerKind = o.kind; root.timerTotal = o.total || 0; root.timerEnd = o.end || 0;
                root.timerHeld = (o.held === undefined) ? -1 : o.held; root.pomoRound = o.round || 1;
                root.deepPrevDnd = !!o.dnd;
                root.nowMs = Date.now();
            } catch (e) {}
        }
        onLoadFailed: root.restored = true
    }
    function saveTimer() {
        timerFile.setText(JSON.stringify({ kind: root.timerKind, total: root.timerTotal, end: root.timerEnd, held: root.timerHeld, round: root.pomoRound, dnd: root.deepPrevDnd }));
    }

    // ── what serp-island-feed sees ──
    property var feed: ({ rec: [], share: false, share_since: 0, mic: null, dl: [], game: null, dir: "" })
    readonly property bool feedWanted: root.style !== "off" && (root.actRec || root.actDl || root.actCalls || root.actGames)
    onFeedWantedChanged: feedProc.running = root.feedWanted
    Process {
        id: feedProc
        command: [root.home + "/.local/bin/serp-island-feed"]
        stdout: SplitParser { onRead: data => root.onFeed(data) }
        onExited: if (root.feedWanted) feedRetry.restart()
    }
    Timer { id: feedRetry; interval: 5000; onTriggered: if (root.feedWanted) feedProc.running = true }
    Component.onCompleted: feedProc.running = root.feedWanted

    function onFeed(line) {
        let o;
        try { o = JSON.parse(line); } catch (e) { return; }
        let old = root.feed;
        o.rec = o.rec || []; o.dl = o.dl || [];
        if (root.actRec && o.rec.length > old.rec.length) {
            let r = o.rec[o.rec.length - 1];
            root.event({ kind: "rec", icon: "󰻃", tone: "red", title: r.kind === "replay" ? "Replay buffer on" : "Recording started",
                         sub: r.kind === "replay" ? "Hover the island to save the last clip" : "Hover the island to stop it", ms: 3000, prio: 3 });
        }
        if (root.actRec && o.share && !old.share)
            root.event({ kind: "share", icon: "󱒃", tone: "red", title: "Your screen is being shared", sub: "The island keeps showing it while it lasts", ms: 3500, prio: 3 });
        if (root.actCalls && o.mic && (!old.mic || old.mic.id !== o.mic.id))
            root.event({ kind: "call", icon: o.mic.call ? "󰏲" : "󰍬", tone: "green", title: o.mic.call ? o.mic.app + " call" : o.mic.app + " is using your mic",
                         sub: o.mic.muted ? "Your mic is muted" : "Hover the island to mute your mic", ms: 3000, prio: 3 });
        if (root.actGames && o.game && (!old.game || old.game.id !== o.game.id))
            root.event({ kind: "game", icon: "󰊗", tone: "accent", title: "Playing " + o.game.name, sub: "Have fun", ms: 3200, prio: 2 });
        if (root.actDl && o.done)
            for (let i = 0; i < o.done.length; i++) {
                let d = o.done[i];
                root.event({ kind: "dldone", icon: "󰄬", tone: "accent", title: d.name, sub: "Downloaded · " + root.fmtBytes(d.size),
                             buttons: [{ label: "Open", action: "open:" + d.path }, { label: "Folder", action: "folder" }], ms: 6000, prio: 3 });
            }
        root.feed = { rec: o.rec, share: !!o.share, share_since: o.share_since || 0, mic: o.mic || null, dl: o.dl, game: o.game || null, dir: o.dir || "" };
        root.nowMs = Date.now();
    }

    // the live activities, most important first
    readonly property var acts: {
        let a = [], f = root.feed, n = root.nowMs / 1000;
        if (root.actRec) {
            for (let i = 0; i < f.rec.length; i++) {
                let r = f.rec[i];
                a.push({ kind: "rec", icon: "󰻃", tone: "red", title: r.kind === "replay" ? "Replay buffer" : "Recording",
                         sub: r.kind === "replay" ? r.app : root.fmtDur(n - r.since), pid: r.pid, replay: r.kind === "replay", progress: -2 });
            }
            if (f.share) a.push({ kind: "share", icon: "󱒃", tone: "red", title: "Sharing screen", sub: f.share_since ? root.fmtDur(n - f.share_since) : "", progress: -2 });
        }
        if (root.actCalls && f.mic)
            a.push({ kind: "call", icon: f.mic.muted ? "󰍭" : (f.mic.call ? "󰏲" : "󰍬"), tone: f.mic.muted ? "dim" : "green",
                     title: f.mic.call ? f.mic.app + " call" : "Mic · " + f.mic.app, sub: root.fmtDur(n - f.mic.since) + (f.mic.muted ? " · muted" : ""),
                     muted: f.mic.muted, progress: -2 });
        if (root.actTimer && root.timerKind !== "") {
            let k = root.timerKind;
            a.push({ kind: "timer", icon: k === "timer" ? "󰔛" : k === "deep" ? "󰽥" : k === "focus" ? "󰔟" : "󰅶", tone: root.timerHeld >= 0 ? "dim" : "accent",
                     title: k === "timer" ? "Timer" : k === "deep" ? "Deep focus" : k === "focus" ? "Focus " + root.pomoRound + "/" + root.pomoRounds : k === "break" ? "Break" : "Long break",
                     sub: root.fmtDur(root.timerLeft) + (root.timerHeld >= 0 ? " · paused" : ""),
                     progress: root.timerTotal > 0 ? Math.min(1, 1 - root.timerLeft / root.timerTotal) : 0, paused: root.timerHeld >= 0, pomo: k !== "timer" && k !== "deep" });
        }
        if (root.actDl)
            for (let i = 0; i < f.dl.length; i++) {
                let d = f.dl[i];
                a.push({ kind: "dl", icon: "󰇚", tone: "accent", title: d.name, sub: root.fmtBytes(d.size) + (d.speed > 0 ? " · " + root.fmtBytes(d.speed) + "/s" : ""), progress: -1 });
            }
        if (root.actGames && f.game) a.push({ kind: "game", icon: "󰊗", tone: "accent", title: f.game.name, sub: root.fmtDur(n - f.game.since), progress: -2 });
        return a;
    }
    function buttonsFor(a) {
        if (!a) return [];
        if (a.kind === "rec") return a.replay ? [{ glyph: "󰆓", action: "recsave" }, { glyph: "󰓛", action: "recstop" }] : [{ glyph: "󰓛", action: "recstop", big: true }];
        if (a.kind === "call") return [{ glyph: a.muted ? "󰍭" : "󰍬", action: "mute", big: true }];
        if (a.kind === "timer") {
            let b = [{ glyph: a.paused ? "󰐊" : "󰏤", action: "pause", big: true }, { text: "+1", action: "add1" }];
            if (a.pomo) b.push({ glyph: "󰒭", action: "skip" });
            b.push({ glyph: "󰓛", action: "stop" });
            return b;
        }
        if (a.kind === "dl") return [{ glyph: "󰉋", action: "folder" }];
        return [];
    }
    // what a click on an activity's own icon does
    function mainAction(a) {
        if (!a) return "";
        return a.kind === "timer" ? "pause" : a.kind === "rec" ? (a.replay ? "recsave" : "recstop") : a.kind === "call" ? "mute" : a.kind === "dl" ? "folder" : "";
    }
    function act(action, a) {
        let dir = root.feed.dir || (root.home + "/Downloads");
        if (action === "pause") root.togglePause();
        else if (action === "add1") root.addMin(1);
        else if (action === "add5") root.addMin(5);
        else if (action === "deep10") root.startDeep(10);
        else if (action === "skip") root.skip();
        else if (action === "stop") root.stop();
        else if (action === "recstop" && a) Quickshell.execDetached(["kill", "-INT", String(a.pid)]);
        else if (action === "recsave" && a) Quickshell.execDetached(["kill", "-USR1", String(a.pid)]);
        else if (action === "mute") Quickshell.execDetached(["pactl", "set-source-mute", "@DEFAULT_SOURCE@", "toggle"]);
        else if (action === "folder") Quickshell.execDetached(["xdg-open", dir]);
        else if (action.indexOf("open:") === 0) Quickshell.execDetached(["xdg-open", action.slice(5)]);
    }

    IpcHandler {
        target: "island"
        function timer(minutes: int): void { root.startTimer(minutes); }
        function pomodoro(): void { root.startPomodoro(); }
        function deep(minutes: int): void { root.startDeep(minutes); }
        function deepToggle(): void { root.toggleDeep(); }
        function pause(): void { root.pause(); }
        function resume(): void { root.resume(); }
        function toggle(): void { root.togglePause(); }
        function stop(): void { root.stop(); }
        function add(minutes: int): void { root.addMin(minutes); }
        function skip(): void { root.skip(); }
        function status(): string {
            root.nowMs = Date.now();
            return JSON.stringify({ style: root.style, timer: root.timerKind, left: root.timerLeft, paused: root.timerHeld >= 0, round: root.pomoRound,
                                    activities: root.acts.map(a => a.kind) });
        }
    }

    Variants {
        model: root.style !== "off" ? Quickshell.screens : []
        delegate: PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            function s(v) { return Math.round(Scaler.s(v)); }

            anchors.top: true
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 0
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "serpantinum-island"
            color: "transparent"
            implicitWidth: Math.max(win.s(480), dashView.wantW + win.s(120))
            // as tall as the bigger of where the shape is going and where it is now, so it isn't cut off while it shrinks
            implicitHeight: Math.max(win.s(130), shape.y + Math.max(win.target.height, shape.height) + win.s(30))
            mask: Region {
                item: shape
                Region { item: bubble; intersection: Intersection.Combine }
            }

            // ── events ──
            property bool ready: false
            Timer { interval: 2500; running: true; onTriggered: win.ready = true }
            property string mode: "idle"            // idle | notif | music | volume | ws | act
            property int prio: 0
            property var notif: ({ app: "", summary: "", body: "", image: "" })
            property var act: ({ kind: "", icon: "", tone: "accent", title: "", sub: "", buttons: [] })
            property int pulse: 0
            function fire(m, p, ms) {
                if (!win.ready) return;
                if (win.mode !== "idle" && p < win.prio) return;
                win.mode = m; win.prio = p; win.pulse++;
                hold.interval = ms;
                if (!hov.hovered) hold.restart();
            }
            // activity events wait their turn instead of being lost behind another one
            property var queue: []
            function dismiss() {
                hold.stop(); win.mode = "idle"; win.prio = 0;
                if (win.queue.length) {
                    let q = win.queue.slice(), next = q.shift();
                    win.queue = q;
                    win.act = next.a; win.fire("act", next.p, next.ms);
                }
            }
            Timer { id: hold; onTriggered: win.dismiss() }
            readonly property bool hovered: hov.hovered
            onHoveredChanged: { if (hovered) hold.stop(); else if (win.mode !== "idle") { hold.interval = win.mode === "act" && win.act.buttons.length ? 4000 : 1200; hold.restart(); } }

            readonly property var acts: root.acts
            readonly property bool live: win.acts.length > 0
            readonly property var lead: win.live ? win.acts[0] : null
            // the dashboard opens once the pointer has rested on the island for a moment, so passing over it doesn't
            property bool dashArmed: false
            readonly property bool dashWanted: root.dash && dashView.has && win.hovered && win.mode === "idle" && !win.live
            onDashWantedChanged: { if (win.dashWanted) dashDelay.restart(); else { dashDelay.stop(); win.dashArmed = false; } }
            Timer { id: dashDelay; interval: root.tm.delay; onTriggered: win.dashArmed = win.dashWanted }
            // with the dashboard on, the island stays as it is while the pointer settles and then opens straight into the
            // dashboard in one movement (it used to show the small song view first, then jump to the dashboard)
            readonly property string view: win.mode !== "idle" ? win.mode
                : win.hovered ? (win.live ? "livehover" : win.dashArmed ? "dash" : win.dashWanted ? "idle" : "hover")
                : (win.live ? "live" : "idle")
            readonly property bool split: root.style === "split"
            readonly property bool small: win.view === "idle" || win.view === "live"

            Connections {
                target: root
                function onEvent(a) {
                    let e = { kind: a.kind || "", icon: a.icon || "", tone: a.tone || "accent", title: a.title || "", sub: a.sub || "", buttons: a.buttons || [] };
                    let p = a.prio || 3, ms = a.ms || 3000;
                    if (!win.ready) return;
                    if ((win.mode === "act" && p <= win.prio) || (win.mode !== "idle" && p < win.prio)) {
                        win.queue = win.queue.concat([{ a: e, p: p, ms: ms }]).slice(-6);
                        return;
                    }
                    win.act = e;
                    win.fire("act", p, ms);
                }
            }
            Connections {
                target: NotificationManager
                function onPopupAdded(uid, n) {
                    if (!root.showNotifs || !n) return;
                    let ns = Config.getSetting("notifications", {});
                    if (ns && ns.dnd) return;
                    win.notif = { app: n.appName || "Notification", summary: n.summary || "", body: n.body || "", image: (n.image ? String(n.image) : "") || (n.appIcon ? String(n.appIcon) : "") };
                    win.fire("notif", 3, 5000);
                }
            }
            Connections {
                target: MprisController
                // not while hovered: the hover view already shows the new track and its controls
                function onTrackTitleChanged() { if (root.showMusic && !win.hovered && MprisController.trackTitle !== "" && MprisController.isPlaying) win.fire("music", 2, 3800); }
            }
            readonly property var sink: Audio.defaultSink
            readonly property int vol: (win.sink && win.sink.audio) ? Math.round(win.sink.audio.volume * 100) : 0
            readonly property bool muted: (win.sink && win.sink.audio) ? win.sink.audio.muted : false
            onVolChanged: if (root.showVolume) win.fire("volume", 2, 1500)
            onMutedChanged: if (root.showVolume) win.fire("volume", 2, 1500)
            readonly property int ws: { let r = Compositor.workspacesRevision; return Compositor.activeWorkspaceIndexFor(win.screen ? win.screen.name : "") + 1; }
            onWsChanged: if (root.showWs && win.ws > 0) win.fire("ws", 1, 1100)

            property date now: new Date()
            Timer { interval: 1000; running: true; repeat: true; onTriggered: win.now = new Date() }
            readonly property bool playing: MprisController.isPlaying
            readonly property bool hasPlayer: MprisController.hasActivePlayer
            readonly property string art: MprisController.artUrl || MprisController.currentArtUrl || ""

            // ── size per view ──
            readonly property int liveRows: Math.min(4, win.acts.length)
            readonly property size target: {
                let st = root.style, v = win.view;
                if (v === "idle") return st === "orb" ? Qt.size(win.s(38), win.s(38)) : st === "notch" ? Qt.size(win.s(196), win.s(32)) : st === "drawer" ? Qt.size(win.s(200), win.s(30)) : st === "split" ? Qt.size(win.s(150), win.s(34)) : Qt.size(win.s(176), win.s(34));
                if (v === "live") return st === "orb" ? Qt.size(win.s(44), win.s(44)) : st === "split" ? Qt.size(win.s(214), win.s(34)) : Qt.size(win.s(254), win.s(34));
                if (v === "livehover") return Qt.size(win.s(410), win.s(16) + win.liveRows * win.s(48) + (win.hasPlayer ? win.s(58) : 0));
                if (v === "dash") return Qt.size(dashView.wantW + win.s(36), dashView.wantH + win.s(root.flush ? 30 : 36));
                if (v === "hover") return win.hasPlayer ? Qt.size(win.s(400), win.s(80)) : Qt.size(win.s(260), win.s(50));
                if (v === "notif") return Qt.size(win.s(420), win.s(74));
                if (v === "act") return Qt.size(win.s(410), win.s(72));
                if (v === "music") return Qt.size(win.s(380), win.s(66));
                if (v === "volume") return Qt.size(win.s(290), win.s(40));
                return Qt.size(win.s(230), win.s(40));
            }

            Item {
                id: shape
                // the size eases (smooth) or springs (spring) towards the view's size; x follows the size as it
                // moves, so the island always grows and shrinks from its centre. (x used to have its own spring,
                // which lagged behind the width: the island grew to one side first, then slid back to the middle.)
                property real wE: win.target.width
                property real hE: win.target.height
                property real wS: win.target.width
                property real hS: win.target.height
                Behavior on wE { NumberAnimation { duration: root.tm.size; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] } }
                Behavior on hE { NumberAnimation { duration: root.tm.size; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] } }
                Behavior on wS { SpringAnimation { spring: 3.2; damping: 0.28; epsilon: 0.5 } }
                Behavior on hS { SpringAnimation { spring: 3.2; damping: 0.3; epsilon: 0.5 } }
                width: root.smooth ? wE : wS
                height: root.smooth ? hE : hS
                // split: the bubble sits beside the shape, so the pair is centred together
                property real splitOff: win.split && win.small ? win.s(34) + win.s(8) : 0
                Behavior on splitOff { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                x: Math.round((win.width - width - splitOff) / 2)
                y: root.flush ? 0 : win.s(14)
                readonly property bool lit: win.view !== "idle"
                readonly property real rad: root.style === "drawer" ? Math.min(height / 2, win.s(24)) : root.style === "notch" ? Math.min(height / 2, win.s(20)) : Math.min(height / 2, win.s(30))
                readonly property color leadTone: win.lead ? root.tone(win.lead.tone) : ThemeBackend.mauve

                // pill, orb, halo, split: a soft glow behind while something is showing
                Rectangle {
                    visible: !root.flush
                    anchors.centerIn: parent
                    width: parent.width + win.s(16); height: parent.height + win.s(16)
                    radius: shape.rad + win.s(8)
                    color: Qt.alpha(win.view === "live" ? shape.leadTone : ThemeBackend.mauve, shape.lit ? (root.style === "halo" ? 0.2 : 0.14) : (root.style === "halo" ? 0.07 : 0))
                    Behavior on color { ColorAnimation { duration: 300 } }
                }
                // orb: the pulse ring on every new event
                Rectangle {
                    id: ring
                    visible: root.style === "orb"
                    anchors.centerIn: parent
                    width: parent.width; height: parent.height; radius: shape.rad
                    color: "transparent"; border.width: win.s(2); border.color: ThemeBackend.mauve
                    opacity: 0
                    SequentialAnimation {
                        id: ringAnim
                        ParallelAnimation {
                            NumberAnimation { target: ring; property: "scale"; from: 1; to: 1.35; duration: 650; easing.type: Easing.OutCubic }
                            NumberAnimation { target: ring; property: "opacity"; from: 0.8; to: 0; duration: 650 }
                        }
                    }
                }
                Connections { target: win; function onPulseChanged() { if (root.style === "orb") ringAnim.restart(); } }

                // halo: a rim of light that runs round the edge
                Rectangle {
                    id: rim
                    visible: root.style === "halo"
                    anchors.fill: parent; anchors.margins: -win.s(1.5)
                    radius: shape.rad + win.s(1.5)
                    property real p: 0
                    NumberAnimation on p { from: -0.2; to: 1.2; duration: 3400; loops: Animation.Infinite; running: rim.visible }
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.alpha(ThemeBackend.mauve, 0.3) }
                        GradientStop { position: Math.max(0.001, Math.min(0.998, rim.p - 0.18)); color: Qt.alpha(ThemeBackend.mauve, 0.3) }
                        GradientStop { position: Math.max(0.002, Math.min(0.999, rim.p)); color: Qt.lighter(ThemeBackend.mauve, 1.25) }
                        GradientStop { position: Math.max(0.003, Math.min(0.9995, rim.p + 0.18)); color: Qt.alpha(ThemeBackend.mauve, 0.3) }
                        GradientStop { position: 1; color: Qt.alpha(ThemeBackend.mauve, 0.3) }
                    }
                }

                // the body
                Rectangle {
                    id: body
                    anchors.fill: parent
                    radius: shape.rad
                    topLeftRadius: root.flush ? 0 : shape.rad
                    topRightRadius: root.flush ? 0 : shape.rad
                    color: root.bodyColour(root.style)
                    border.width: (root.flush || root.style === "halo") ? 0 : (root.style === "orb" ? win.s(1.5) : 1)
                    border.color: Qt.alpha(win.view === "live" ? shape.leadTone : ThemeBackend.mauve, shape.lit ? 0.75 : (root.style === "orb" ? 0.5 : 0.25))
                    Behavior on border.color { ColorAnimation { duration: 250 } }
                    gradient: root.style === "orb" ? orbFill : null
                    Gradient {
                        id: orbFill
                        GradientStop { position: 0; color: Qt.tint(Qt.alpha(ThemeBackend.crust, 0.96), Qt.alpha(ThemeBackend.mauve, 0.22)) }
                        GradientStop { position: 1; color: Qt.alpha(ThemeBackend.crust, 0.97) }
                    }
                    // notch: the lit lower edge
                    Rectangle {
                        visible: root.style === "notch"
                        anchors.bottom: parent.bottom
                        x: shape.rad; width: parent.width - shape.rad * 2; height: win.s(2)
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 0.5; color: Qt.alpha(win.view === "live" ? shape.leadTone : ThemeBackend.mauve, shape.lit ? 0.95 : 0.5) }
                            GradientStop { position: 1; color: "transparent" }
                        }
                    }
                    // live: the timer's progress along the lower edge
                    Rectangle {
                        visible: win.view === "live" && root.style !== "orb" && win.lead !== null && win.lead.progress >= 0
                        anchors.bottom: parent.bottom; anchors.bottomMargin: win.s(3)
                        x: shape.rad * 0.6; height: win.s(2); radius: height / 2
                        width: (parent.width - shape.rad * 1.2) * (win.lead ? Math.max(0, win.lead.progress) : 0)
                        color: shape.leadTone
                        Behavior on width { NumberAnimation { duration: 900 } }
                    }
                }
                // notch and drawer: curved shoulders where it meets the top edge (the drawer's are wider and softer)
                Shape {
                    id: shoulderL
                    visible: root.flush
                    readonly property real r: root.style === "drawer" ? win.s(24) : win.s(12)
                    x: -r; y: 0; width: r; height: r
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1; fillColor: body.color
                        startX: 0; startY: 0
                        PathLine { x: shoulderL.r; y: 0 }
                        PathLine { x: shoulderL.r; y: shoulderL.r }
                        PathArc { x: 0; y: 0; radiusX: shoulderL.r; radiusY: shoulderL.r; direction: PathArc.Counterclockwise }
                    }
                }
                Shape {
                    id: shoulderR
                    visible: root.flush
                    readonly property real r: root.style === "drawer" ? win.s(24) : win.s(12)
                    x: shape.width; y: 0; width: r; height: r
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1; fillColor: body.color
                        startX: 0; startY: 0
                        PathLine { x: 0; y: shoulderR.r }
                        PathArc { x: shoulderR.r; y: 0; radiusX: shoulderR.r; radiusY: shoulderR.r; direction: PathArc.Clockwise }
                    }
                }
                // orb with an activity: its progress (or a full ring) round the edge
                Shape {
                    visible: root.style === "orb" && win.view === "live"
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: win.s(2.5); strokeColor: shape.leadTone; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: shape.width / 2; centerY: shape.height / 2
                            radiusX: shape.width / 2 - win.s(2.5); radiusY: shape.height / 2 - win.s(2.5)
                            startAngle: -90
                            sweepAngle: win.lead && win.lead.progress >= 0 ? 360 * win.lead.progress : 360
                        }
                    }
                }

                // ── contents: one layer per view, cross-faded ──
                Item {
                    id: content
                    anchors.fill: parent
                    anchors.leftMargin: Math.min(shape.height * 0.3, win.s(16)); anchors.rightMargin: Math.min(shape.height * 0.3, win.s(16))
                    clip: true

                    // idle
                    Item {
                        anchors.fill: parent
                        opacity: win.view === "idle" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB0
                            // smooth: the old view goes quickly, the new one comes in once the shape has started to move
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB0.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 180 : fadeB0.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        // orb: the music bars or the workspace number
                        Item {
                            visible: root.style === "orb"
                            anchors.centerIn: parent
                            width: win.s(20); height: win.s(16)
                            Eq { anchors.centerIn: parent; visible: win.playing; on: win.playing; h: win.s(14) }
                            Text { anchors.centerIn: parent; visible: !win.playing; text: String(win.ws); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(14); font.weight: Font.Black; color: ThemeBackend.mauve }
                        }
                        // pill / notch / halo / split: workspace, time, bars or date (split keeps the workspace in its bubble)
                        Row {
                            visible: root.style !== "orb"
                            anchors.centerIn: parent
                            spacing: win.s(10)
                            Rectangle {
                                visible: !win.split
                                anchors.verticalCenter: parent.verticalCenter
                                width: win.s(20); height: width; radius: width / 2
                                color: Qt.alpha(ThemeBackend.mauve, 0.22)
                                Text { anchors.centerIn: parent; text: String(win.ws); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(11); font.weight: Font.Black; color: ThemeBackend.mauve }
                            }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDateTime(win.now, "hh:mm"); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(14); font.weight: Font.Black; color: ThemeBackend.text }
                            Eq { anchors.verticalCenter: parent.verticalCenter; visible: win.playing; on: win.playing; h: win.s(14) }
                            Text { anchors.verticalCenter: parent.verticalCenter; visible: !win.playing; text: Qt.formatDateTime(win.now, "ddd d"); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(11); font.weight: Font.Bold; color: ThemeBackend.subtext0 }
                        }
                    }

                    // live: the most important activity, small
                    Item {
                        anchors.fill: parent
                        opacity: win.view === "live" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB1
                            // smooth: the old view goes quickly, the new one comes in once the shape has started to move
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB1.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 180 : fadeB1.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        Text {
                            visible: root.style === "orb"
                            anchors.centerIn: parent
                            text: win.lead ? win.lead.icon : ""
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(16); color: shape.leadTone
                            SequentialAnimation on opacity {
                                running: root.style === "orb" && win.lead !== null && win.lead.tone === "red"; loops: Animation.Infinite
                                NumberAnimation { to: 0.35; duration: 700 } NumberAnimation { to: 1; duration: 700 }
                            }
                        }
                        Row {
                            visible: root.style !== "orb"
                            anchors.centerIn: parent
                            spacing: win.s(8)
                            Text {
                                id: liveIcon
                                visible: !win.split
                                anchors.verticalCenter: parent.verticalCenter
                                text: win.lead ? win.lead.icon : ""
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(15); color: shape.leadTone
                                SequentialAnimation on opacity {
                                    running: win.lead !== null && win.lead.tone === "red"; loops: Animation.Infinite
                                    NumberAnimation { to: 0.35; duration: 700 } NumberAnimation { to: 1; duration: 700 }
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, content.width - liveSub.implicitWidth - win.s(60))
                                elide: Text.ElideRight
                                text: win.lead ? win.lead.title : ""
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(12); font.weight: Font.Bold; color: ThemeBackend.text
                            }
                            Text {
                                id: liveSub
                                anchors.verticalCenter: parent.verticalCenter
                                text: win.lead ? win.lead.sub.split(" · ")[0] : ""
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(12); font.weight: Font.Black; color: shape.leadTone
                            }
                            Rectangle {
                                visible: win.acts.length > 1
                                anchors.verticalCenter: parent.verticalCenter
                                width: win.s(20); height: win.s(16); radius: height / 2
                                color: Qt.alpha(ThemeBackend.mauve, 0.22)
                                Text { anchors.centerIn: parent; text: "+" + (win.acts.length - 1); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(9); font.weight: Font.Black; color: ThemeBackend.mauve }
                            }
                        }
                    }

                    // hover with activities: every activity with its controls, then the music
                    Column {
                        anchors.fill: parent
                        anchors.topMargin: win.s(8)
                        opacity: win.view === "livehover" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB10
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB10.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 200 : fadeB10.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        Repeater {
                            model: win.acts.slice(0, 4)
                            delegate: IslandActRow {
                                required property var modelData
                                a: modelData; width: content.width; height: win.s(48)
                                tc: root.tone(modelData.tone); buttons: root.buttonsFor(modelData)
                                onActed: action => root.act(action, modelData)
                            }
                        }
                        Item {
                            visible: win.hasPlayer
                            width: content.width; height: win.s(58)
                            Rectangle { width: parent.width; height: 1; color: Qt.alpha(ThemeBackend.text, 0.08) }
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: win.s(10)
                                Cover { size: win.s(40); src: win.art; onClicked: ShellRouter.toggle("music", "") }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: content.width - win.s(40) - win.s(10) * 2 - miniControls.width
                                    Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackTitle || "Nothing playing"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(12); font.weight: Font.Bold; color: ThemeBackend.text }
                                    Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackArtist || ""; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(10); color: ThemeBackend.subtext0 }
                                }
                                Row {
                                    id: miniControls
                                    anchors.verticalCenter: parent.verticalCenter
                                    Btn { glyph: "󰒮"; onClicked: { let p = MprisController.activePlayer; if (p && p.canGoPrevious) p.previous(); } }
                                    Btn { glyph: win.playing ? "󰏤" : "󰐊"; onClicked: { let p = MprisController.activePlayer; if (p && p.canTogglePlaying) p.togglePlaying(); } }
                                    Btn { glyph: "󰒭"; onClicked: { let p = MprisController.activePlayer; if (p && p.canGoNext) p.next(); } }
                                }
                            }
                        }
                    }

                    // dash: the dashboard tiles
                    IslandGrid {
                        id: dashView
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: root.flush ? -win.s(2) : 0
                        layout: root.dashLayout
                        cols: root.dashCols
                        cellSize: root.dashCell
                        open: win.view === "dash"
                        opacity: win.view === "dash" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeBdash
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeBdash.targetValue > 0.5 ? root.tm.dpause : 0 }
                                NumberAnimation { duration: !root.smooth ? 200 : fadeBdash.targetValue > 0.5 ? root.tm.dfade : 90; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    // hover: music controls, or the date
                    Item {
                        anchors.fill: parent
                        opacity: win.view === "hover" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB11
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB11.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 200 : fadeB11.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        Row {
                            visible: win.hasPlayer
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: win.s(12)
                            Cover { size: win.s(56); src: win.art; onClicked: ShellRouter.toggle("music", "") }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: content.width - win.s(56) - win.s(12) * 2 - controls.width
                                spacing: win.s(2)
                                Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackTitle || "Nothing playing"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(13); font.weight: Font.Bold; color: ThemeBackend.text }
                                Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackArtist || ""; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(11); color: ThemeBackend.subtext0 }
                                Rectangle {
                                    width: parent.width; height: win.s(3); radius: height / 2; color: Qt.alpha(ThemeBackend.mauve, 0.2)
                                    Rectangle { height: parent.height; radius: height / 2; color: ThemeBackend.mauve; width: parent.width * ((MprisController.activePlayer && MprisController.activePlayer.length > 0) ? Math.min(1, MprisController.livePosition / MprisController.activePlayer.length) : 0) }
                                }
                            }
                            Row {
                                id: controls
                                anchors.verticalCenter: parent.verticalCenter
                                Btn { glyph: "󰒮"; onClicked: { let p = MprisController.activePlayer; if (p && p.canGoPrevious) p.previous(); } }
                                Btn { glyph: win.playing ? "󰏤" : "󰐊"; big: true; onClicked: { let p = MprisController.activePlayer; if (p && p.canTogglePlaying) p.togglePlaying(); } }
                                Btn { glyph: "󰒭"; onClicked: { let p = MprisController.activePlayer; if (p && p.canGoNext) p.next(); } }
                            }
                        }
                        Column {
                            visible: !win.hasPlayer
                            anchors.centerIn: parent
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(win.now, "hh:mm"); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(18); font.weight: Font.Black; color: ThemeBackend.text }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(win.now, "dddd d MMMM") + "  ·  workspace " + win.ws; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(11); color: ThemeBackend.subtext0 }
                        }
                    }

                    // notification
                    Item {
                        anchors.fill: parent
                        opacity: win.view === "notif" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB12
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB12.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 200 : fadeB12.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: win.s(12)
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: win.s(44); height: width; radius: win.s(12)
                                color: Qt.alpha(ThemeBackend.mauve, 0.2)
                                clip: true
                                Image { id: nImg; anchors.fill: parent; anchors.margins: win.s(4); source: win.notif.image; fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(win.s(88), win.s(88)); visible: status === Image.Ready }
                                Text { anchors.centerIn: parent; visible: nImg.status !== Image.Ready; text: "󰂚"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(20); color: ThemeBackend.mauve }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: content.width - win.s(56)
                                spacing: win.s(1)
                                Text { width: parent.width; elide: Text.ElideRight; text: win.notif.app.toUpperCase(); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(9); font.weight: Font.Black; font.letterSpacing: 1; color: ThemeBackend.mauve }
                                Text { width: parent.width; elide: Text.ElideRight; text: win.notif.summary; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(13); font.weight: Font.Bold; color: ThemeBackend.text }
                                Text { width: parent.width; elide: Text.ElideRight; maximumLineCount: 1; text: win.notif.body.replace(/<[^>]*>/g, "").replace(/\n/g, " "); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(11); color: ThemeBackend.subtext0 }
                            }
                        }
                    }

                    // an activity event (timer done, recording started, download finished ...)
                    Item {
                        anchors.fill: parent
                        opacity: win.view === "act" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB13
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB13.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 200 : fadeB13.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: win.s(12)
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: win.s(44); height: width; radius: width / 2
                                color: Qt.alpha(root.tone(win.act.tone), 0.2)
                                border.width: 1; border.color: Qt.alpha(root.tone(win.act.tone), 0.5)
                                Text { anchors.centerIn: parent; text: win.act.icon; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(20); color: root.tone(win.act.tone) }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: content.width - win.s(56) - actButtons.width - win.s(12)
                                spacing: win.s(2)
                                Text { width: parent.width; elide: Text.ElideRight; text: win.act.title; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(13); font.weight: Font.Bold; color: ThemeBackend.text }
                                Text { width: parent.width; elide: Text.ElideRight; text: win.act.sub; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(11); color: ThemeBackend.subtext0 }
                            }
                            Row {
                                id: actButtons
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: win.s(6)
                                Repeater {
                                    model: win.act.buttons
                                    delegate: IslandTextBtn {
                                        required property var modelData
                                        required property int index
                                        label: modelData.label
                                        filled: index === 0
                                        onClicked: { if (modelData.action !== "dismiss") root.act(modelData.action, null); win.dismiss(); }
                                    }
                                }
                            }
                        }
                    }

                    // new track
                    Item {
                        anchors.fill: parent
                        opacity: win.view === "music" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB14
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB14.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 200 : fadeB14.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: win.s(12)
                            Cover { size: win.s(46); src: win.art; spin: true }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: content.width - win.s(46) - win.s(12) * 2 - win.s(24)
                                spacing: win.s(1)
                                Text { text: "NOW PLAYING"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(9); font.weight: Font.Black; font.letterSpacing: 1; color: ThemeBackend.mauve }
                                Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackTitle; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(13); font.weight: Font.Bold; color: ThemeBackend.text }
                                Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackArtist; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(11); color: ThemeBackend.subtext0 }
                            }
                            Eq { anchors.verticalCenter: parent.verticalCenter; on: win.playing; h: win.s(18) }
                        }
                    }

                    // volume
                    Row {
                        anchors.centerIn: parent
                        opacity: win.view === "volume" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB15
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB15.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 150 : fadeB15.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        spacing: win.s(10)
                        Text { anchors.verticalCenter: parent.verticalCenter; text: win.muted ? "󰝟" : win.vol > 66 ? "󰕾" : win.vol > 33 ? "󰖀" : "󰕿"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(17); color: win.muted ? ThemeBackend.overlay1 : ThemeBackend.mauve }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: content.width - win.s(80); height: win.s(6); radius: height / 2
                            color: Qt.alpha(ThemeBackend.mauve, 0.18)
                            Rectangle {
                                height: parent.height; radius: height / 2
                                width: parent.width * Math.min(1, win.vol / 100)
                                color: win.muted ? ThemeBackend.overlay1 : ThemeBackend.mauve
                                Behavior on width { NumberAnimation { duration: 120 } }
                            }
                        }
                        Text { anchors.verticalCenter: parent.verticalCenter; width: win.s(30); horizontalAlignment: Text.AlignRight; text: win.muted ? "off" : String(win.vol); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(12); font.weight: Font.Bold; color: ThemeBackend.text }
                    }

                    // workspace
                    Row {
                        anchors.centerIn: parent
                        opacity: win.view === "ws" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity {
                            id: fadeB16
                            SequentialAnimation {
                                PauseAnimation { duration: root.smooth && fadeB16.targetValue > 0.5 ? root.tm.pause : 0 }
                                NumberAnimation { duration: !root.smooth ? 150 : fadeB16.targetValue > 0.5 ? root.tm.fade : 100; easing.type: Easing.OutCubic }
                            }
                        }
                        spacing: win.s(10)
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Workspace"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(12); font.weight: Font.Bold; color: ThemeBackend.subtext0 }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: String(win.ws); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.s(18); font.weight: Font.Black; color: ThemeBackend.mauve }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: win.s(4)
                            Repeater {
                                model: Math.max(win.ws, Compositor.workspaceCountFor(win.screen ? win.screen.name : "", 5))
                                delegate: Rectangle {
                                    required property int index
                                    width: index + 1 === win.ws ? win.s(14) : win.s(5); height: win.s(5); radius: height / 2
                                    color: index + 1 === win.ws ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.text, 0.3)
                                    Behavior on width { NumberAnimation { duration: 200 } }
                                }
                            }
                        }
                    }
                }

                HoverHandler { id: hov }
                TapHandler {
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onTapped: (pt, button) => {
                        if (button === Qt.RightButton || win.mode !== "idle") { win.dismiss(); return; }
                        if (win.view === "dash") return;          // the tiles have their own buttons
                        ShellRouter.toggle(win.hasPlayer ? "music" : "calendar", "");
                    }
                }
            }

            // split: the little bubble beside the shape (the workspace, or the activity's icon with its progress)
            Item {
                id: bubble
                visible: win.split
                width: win.split ? win.s(34) : 0; height: win.split ? win.s(34) : 0   // no size when unused: it is part of the input mask
                x: shape.x + shape.width + win.s(8)
                y: shape.y
                opacity: win.small ? 1 : 0
                scale: win.small ? 1 : 0.4
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + win.s(12); height: width; radius: width / 2
                    color: Qt.alpha(win.lead ? shape.leadTone : ThemeBackend.mauve, win.live ? 0.16 : 0.06)
                }
                Rectangle {
                    anchors.fill: parent; radius: width / 2
                    color: Qt.alpha(ThemeBackend.crust, 0.96)
                    border.width: 1; border.color: Qt.alpha(win.lead ? shape.leadTone : ThemeBackend.mauve, win.live ? 0.8 : 0.3)
                }
                Shape {
                    visible: win.lead !== null && win.lead.progress >= 0
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: win.s(2); strokeColor: shape.leadTone; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: bubble.width / 2; centerY: bubble.height / 2
                            radiusX: bubble.width / 2 - win.s(2); radiusY: bubble.height / 2 - win.s(2)
                            startAngle: -90; sweepAngle: win.lead ? 360 * Math.max(0, win.lead.progress) : 0
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: win.lead ? win.lead.icon : String(win.ws)
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: win.lead ? win.s(15) : win.s(13); font.weight: Font.Black
                    color: win.lead ? shape.leadTone : ThemeBackend.mauve
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: win.lead ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (win.lead) root.act(root.mainAction(win.lead), win.lead)
                }
            }

            // ── little parts ──
            component Eq: Row {
                id: eq
                property bool on: false
                property real h: 14
                spacing: Math.round(Scaler.s(2))
                Repeater {
                    model: 4
                    delegate: Rectangle {
                        required property int index
                        width: Math.round(Scaler.s(3)); radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        property real k: 0.4
                        height: Math.max(width, eq.h * k)
                        color: ThemeBackend.mauve
                        Behavior on k { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
                        Timer { interval: 190 + index * 37; running: eq.on && eq.visible; repeat: true; onTriggered: parent.k = 0.25 + Math.random() * 0.75 }
                    }
                }
            }
            component Cover: ClippingRectangle {
                id: cv
                property real size: 48
                property string src: ""
                property bool spin: false
                signal clicked()
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                width: size; height: size; radius: spin ? size / 2 : Math.round(Scaler.s(12))
                color: Qt.alpha(ThemeBackend.mauve, 0.22)
                Image { anchors.fill: parent; source: cv.src; fillMode: Image.PreserveAspectCrop; visible: cv.src !== "" }
                Text { anchors.centerIn: parent; visible: cv.src === ""; text: "󰝚"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: cv.size * 0.4; color: ThemeBackend.mauve }
                RotationAnimation on rotation { from: 0; to: 360; duration: 9000; loops: Animation.Infinite; running: cv.spin && cv.visible }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cv.clicked() }
            }
            component Btn: Item {
                id: b
                property string glyph: ""
                property string label: ""
                property bool big: false
                signal clicked()
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                width: Math.round(Scaler.s(big ? 40 : 32)); height: width
                Rectangle { anchors.fill: parent; radius: width / 2; color: b.big ? ThemeBackend.mauve : (bm.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.18) : "transparent") }
                Text {
                    anchors.centerIn: parent; text: b.label !== "" ? b.label : b.glyph
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(b.label !== "" ? 12 : (b.big ? 18 : 16))); font.weight: b.label !== "" ? Font.Black : Font.Normal
                    color: b.big ? ThemeBackend.crust : (bm.containsMouse ? ThemeBackend.mauve : ThemeBackend.text)
                }
                MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
            }
        }
    }
}
