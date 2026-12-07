import QtQuick
import Quickshell
import Quickshell.Io
import "../"
import "../reusables"
import "../WindowRegistry.js" as WindowRegistry
import "../launcher/SearchProviders.js" as SearchProviders

// launcher-styles: the search behind every new launcher style. One box finds apps, Settings pages, open windows,
// files, maths, ">" commands, "?" web searches and ":" emoji. Ranking and launching match the classic launcher
// (serpantinum-core launcher rank / log), so both learn from the same history.
//
// results: [{ kind, section, name, description, icon, fontIcon, payload, score }]
// kinds: app widget setting window file emoji calc command search hint
Item {
    id: eng
    visible: false

    property bool open: false
    property string query: ""
    property var results: []
    property int selected: 0
    property int version: 0            // bumps whenever results change: styles animate on it
    property bool actionsOpen: false
    property int actionIndex: 0
    property int emptyCount: 10        // how many frequent apps to show with an empty box
    property int maxResults: 0         // a style that shows fewer sets this; arrows then cycle through those
    property var screen: null

    signal closeRequested()
    signal launched(int index)         // just before the launcher closes after starting something

    readonly property var current: eng.selected >= 0 && eng.selected < eng.results.length ? eng.results[eng.selected] : null
    readonly property var actions: eng.actionsFor(eng.current)

    readonly property var settingsRaw: (typeof Config !== "undefined" && Config.rawSettings && Config.rawSettings.launcher) ? Config.rawSettings.launcher : ({})
    readonly property string terminalCommand: eng.settingsRaw.terminalCommand !== undefined ? eng.settingsRaw.terminalCommand : "kitty -e"
    readonly property string searchProvider: eng.settingsRaw.searchProvider !== undefined ? eng.settingsRaw.searchProvider : SearchProviders.DEFAULT_ID

    property var allApps: []
    property var usageRanks: LauncherController.usageRanks || ({ "focus": {}, "launch": {}, "context": {} })
    property var fileHits: []
    property string fileQuery: ""
    property var emojiSearch: null

    readonly property var sectionNames: ({
        app: "Apps", widget: "Apps", setting: "Settings", window: "Windows", file: "Files", emoji: "Emoji",
        calc: "Answer", command: "Run", search: "Web", hint: ""
    })

    // Settings pages anyone might look for, with extra words to find them by
    readonly property var settingsPages: [
        ["general_main", "General", "󰒓", "shell basics language"],
        ["general_weather", "Weather", "󰖕", "location forecast"],
        ["display_general", "Display", "󰍹", "monitor screen scale resolution"],
        ["display_widgets", "Widgets", "󰕰", "desktop clock"],
        ["display_chroma_panel", "Chroma", "󰏘", "colour filter saturation vibrance"],
        ["theme_appearance", "Appearance", "󰏘", "theme colours dark light blur radius"],
        ["theme_apps", "App theming", "󰏗", "gtk qt kitty theme"],
        ["theme_fonts_cursors", "Fonts & cursors", "󰛖", "font cursor size"],
        ["theme_wallpapers", "Wallpaper folder & slideshow", "󰸉", "wallpaper background slideshow"],
        ["theme_picker", "Wallpaper picker", "󰋩", "wallpaper picker layout"],
        ["theme_colours", "Colours from wallpaper", "󰏘", "accent palette auto"],
        ["theme_wpe", "Wallpaper Engine", "󰓓", "steam workshop animated"],
        ["bar_general", "Bar", "󰍜", "panel top position"],
        ["bar_modules", "Bar modules", "󰐱", "panel widgets tray"],
        ["dock", "Dock", "󰮯", "taskbar"],
        ["launcher_look", "Launcher look", "󰵆", "launcher style prism orbit"],
        ["launcher_options", "Launcher options", "󰵆", "launcher classic terminal search engine"],
        ["osd", "On-screen display", "󰕾", "volume brightness popup"],
        ["notifications_main", "Notifications", "󰂚", "do not disturb history"],
        ["screenshot", "Screenshot", "󰹑", "capture record"],
        ["desktop_windows", "Windows", "󰖲", "gaps borders rounding blur shadow"],
        ["desktop_tiling", "Tiling", "󰕴", "layout dwindle master scrolling"],
        ["desktop_motion", "Motion", "󰑮", "animations speed"],
        ["desktop_input", "Keyboard & mouse", "󰌌", "keyboard layout mouse sensitivity touchpad"],
        ["desktop_keybinds", "Keybinds", "󰌓", "shortcuts keys hotkeys"],
        ["gaming", "Gaming", "󰊗", "games steam performance"],
        ["apps_defaults", "Default apps", "󰀻", "browser editor open with"],
        ["apps_autostart", "Autostart", "󰐥", "startup login"],
        ["display_lock_look", "Lock screen look", "󰷛", "lock style clock"],
        ["display_lockscreen", "Lock screen security", "󰌾", "password fingerprint"],
        ["idle", "Idle & sleep", "󰒲", "suspend timeout screen off"],
        ["system_main", "System", "󰍛", "updates power snapshots"],
        ["boot_menu", "Boot menu", "󰒓", "refind limine grub windows startup"],
        ["wellbeing", "Wellbeing", "󰄉", "screen time limits"],
        ["about", "About", "󰋽", "version"]
    ]

    function s(v) { return Scaler.s(v); }

    function item(kind, name, description, icon, fontIcon, score, payload) {
        return { kind: kind, section: eng.sectionNames[kind] || "", name: name || "", description: description || "",
                 icon: icon || "", fontIcon: fontIcon || "", score: score || 0, payload: payload || "" };
    }

    // ---- data -----------------------------------------------------------------------------------------------
    Process {
        id: rankFetcher
        command: ["serpantinum-core", "launcher", "rank"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (this.text && this.text.trim().length > 0) {
                        LauncherController.usageRanks = JSON.parse(this.text);
                        eng.loadApps();
                        eng.refresh(true);
                    }
                } catch (e) {}
            }
        }
    }

    function loadApps() {
        let arr = [];
        let r = eng.usageRanks;
        if (typeof DesktopEntries !== "undefined" && DesktopEntries.applications && DesktopEntries.applications.values) {
            let entries = DesktopEntries.applications.values;
            for (let i = 0; i < entries.length; i++) {
                let e = entries[i];
                if (e.noDisplay) continue;
                let wm = (e.startupClass || "").toLowerCase();
                let id = e.id.toLowerCase();
                let base = id.endsWith(".desktop") ? id.slice(0, -8) : id;
                let nm = (e.name || "").toLowerCase();
                let f = r.focus[wm] || r.focus[base] || r.focus[nm] || 0;
                let l = r.launch[e.name] || 0;
                let c = r.context ? (r.context[wm] || r.context[base] || r.context[nm] || 0) : 0;
                arr.push({ kind: "app", payload: e.id, name: e.name, description: e.comment || e.genericName || "",
                           terms: [e.genericName || ""].concat(e.keywords || []).join(" ").toLowerCase(),
                           icon: e.icon || "", fontIcon: "", score: f + l + 0.5 * c });
            }
        }
        let widgets = WindowRegistry.getWidgetLauncherEntries ? WindowRegistry.getWidgetLauncherEntries(typeof I18n !== "undefined" ? I18n : null) : [];
        for (let j = 0; j < widgets.length; j++) {
            let w = widgets[j];
            let sc = (r.launch && (r.launch[w.id] || r.launch[w.name] || r.launch["qs-widget-" + w.id])) || 0;
            arr.push({ kind: "widget", payload: w.id, name: w.name, description: w.description || "", terms: "",
                       icon: w.icon || "", fontIcon: w.fontIcon || "", score: sc });
        }
        arr.sort((a, b) => a.score !== b.score ? b.score - a.score : a.name.localeCompare(b.name));
        let seen = {}, out = [];
        for (let k = 0; k < arr.length; k++) {
            if (seen[arr[k].name]) continue;
            seen[arr[k].name] = true;
            out.push(arr[k]);
        }
        eng.allApps = out;
    }

    Connections {
        target: (typeof DesktopEntries !== "undefined") ? DesktopEntries : null
        ignoreUnknownSignals: true
        function onApplicationsChanged() { if (eng.open) { eng.loadApps(); eng.refresh(); } }
    }

    SubscriptionGate { target: WindowTracker; wanted: eng.open }

    Process {
        id: fileSearch
        stdout: StdioCollector {
            onStreamFinished: {
                let hits = [];
                try {
                    let parsed = JSON.parse(this.text || "[]");
                    for (let i = 0; i < parsed.length && hits.length < 4; i++) hits.push(parsed[i]);
                } catch (e) {}
                eng.fileHits = hits;
                if (eng.open && eng.fileQuery === eng.query.trim()) eng.refresh(true);
            }
        }
    }
    Timer {
        id: fileDebounce
        interval: 220
        onTriggered: {
            let q = eng.query.trim();
            if (q.length < 3 || /^[>?:]/.test(q)) return;
            eng.fileQuery = q;
            fileSearch.running = false;
            fileSearch.command = ["serpantinum-core", "launcher", "files", q];
            fileSearch.running = true;
        }
    }

    function ensureEmoji() {
        if (eng.emojiSearch) return eng.emojiSearch;
        let comp = Qt.createComponent(Qt.resolvedUrl("../launcher/EmojiSearch.qml"));
        if (comp.status === Component.Ready) eng.emojiSearch = comp.createObject(eng);
        return eng.emojiSearch;
    }

    // ---- matching ---------------------------------------------------------------------------------------------
    function subseq(sub, str) {
        let i = 0;
        for (let j = 0; j < str.length && i < sub.length; j++) if (sub[i] === str[j]) i++;
        return i === sub.length;
    }
    function quality(q, name, desc, terms) {
        let n = name.toLowerCase();
        if (n === q) return 1000000;
        if (n.startsWith(q)) return 500000;
        if (n.split(/[\s\-_.&]+/).some(w => w.startsWith(q))) return 200000;
        if (n.includes(q)) return 100000;
        if ((terms || "").split(/\s+/).some(w => w.startsWith(q))) return 20000;
        if ((desc || "").toLowerCase().split(/[\s,.]+/).some(w => w.startsWith(q))) return 10000;
        if (q.length >= 3 && eng.subseq(q, n) && n[0] === q[0]) return 1000;
        return 0;
    }

    function evaluateMath(expr) {
        let t = expr.trim();
        if (!t || /^[>?:]/.test(t)) return null;
        if (!/[\+\-\*\/\%\^]/.test(t) && !/\b(sqrt|sin|cos|tan|abs|log|pow|pi)\b/i.test(t)) return null;
        let p = t.replace(/×/g, "*").replace(/÷/g, "/").replace(/(\d),(\d)/g, "$1.$2")
            .replace(/\bpi\b/gi, "Math.PI").replace(/\bsqrt\b/gi, "Math.sqrt").replace(/\bsin\b/gi, "Math.sin")
            .replace(/\bcos\b/gi, "Math.cos").replace(/\btan\b/gi, "Math.tan").replace(/\babs\b/gi, "Math.abs")
            .replace(/\blog\b/gi, "Math.log").replace(/\bpow\b/gi, "Math.pow").replace(/\^/g, "**");
        if (!/^[\d\s\+\-\*\/\%\(\)\.,]+$/.test(p.replace(/Math\.(PI|sqrt|sin|cos|tan|abs|log|pow)/g, ""))) return null;
        try {
            let v = Function('"use strict"; return (' + p + ')')();
            if (typeof v === "number" && isFinite(v)) return String(Math.round(v * 1e12) / 1e12);
        } catch (e) {}
        return null;
    }

    function refresh(keepSelection) {
        let raw = eng.query.trim();
        let q = raw.toLowerCase();
        let out = [];
        let prevKey = keepSelection && eng.current ? eng.current.kind + "|" + eng.current.payload : "";

        if (raw.startsWith(">")) {
            let cmd = raw.substring(1).trim();
            out.push(cmd ? eng.item("command", cmd, "Run in a terminal", "", "󰆍", 0, cmd)
                         : eng.item("hint", "Type a command", "It runs in your terminal", "", "󰆍", 0, ""));
        } else if (raw.startsWith("?")) {
            let term = raw.substring(1).trim();
            let prov = SearchProviders.find(eng.searchProvider);
            out.push(term ? eng.item("search", term, "Search " + prov.name, "", "󰖟", 0, SearchProviders.urlFor(eng.searchProvider, term))
                          : eng.item("hint", "Search the web", "Type what to look for on " + prov.name, "", "󰖟", 0, ""));
        } else if (raw.startsWith(":")) {
            let es = eng.ensureEmoji();
            let hits = es ? es.search(raw.substring(1).trim(), 24) : [];
            for (let i = 0; i < hits.length; i++)
                out.push(eng.item("emoji", hits[i].name, "Copy " + hits[i].emoji, "", hits[i].emoji, 0, hits[i].emoji));
            if (out.length === 0) out.push(eng.item("hint", "No emoji found", "Try another word after the colon", "", "󰞅", 0, ""));
        } else if (q.length === 0) {
            for (let i = 0; i < eng.allApps.length && out.length < eng.emptyCount; i++) {
                let a = eng.allApps[i];
                out.push(eng.item(a.kind, a.name, a.description, a.icon, a.fontIcon, a.score, a.payload));
            }
        } else {
            let calc = eng.evaluateMath(raw);
            if (calc !== null) out.push(eng.item("calc", calc, raw + "  ·  Enter copies it", "", "󰃬", 0, calc));
            // groups of matches; the group with the strongest name match goes first
            let groups = [];
            let apps = [], appBest = 0;
            for (let i = 0; i < eng.allApps.length; i++) {
                let a = eng.allApps[i];
                let m = eng.quality(q, a.name, a.description, a.terms);
                if (m > 0) { apps.push(eng.item(a.kind, a.name, a.description, a.icon, a.fontIcon, a.score + m, a.payload)); appBest = Math.max(appBest, m); }
            }
            apps.sort((a, b) => a.score !== b.score ? b.score - a.score : a.name.localeCompare(b.name));
            groups.push({ best: appBest + 1, items: apps.slice(0, 8) });
            let sets = [];
            for (let i = 0; i < eng.settingsPages.length; i++) {
                let p = eng.settingsPages[i];
                let m = eng.quality(q, p[1], "", p[3]);
                if (m > 0) sets.push(eng.item("setting", p[1], "Settings", "", p[2], m, p[0]));
            }
            sets.sort((a, b) => b.score - a.score);
            groups.push({ best: sets.length ? sets[0].score : 0, items: sets.slice(0, 3) });
            let wins = WindowTracker.windows || [];
            let ws = [];
            for (let i = 0; i < wins.length; i++) {
                let w = wins[i];
                let entry = w.desktopId ? (DesktopEntries.byId(w.desktopId) || DesktopEntries.byId(String(w.desktopId).replace(/\.desktop$/, ""))) : null;
                let appName = entry && entry.name ? entry.name : (w.appId || "");
                let title = w.title || appName;
                let m = eng.quality(q, title, appName, String(w.appId || "").toLowerCase());
                if (m > 0) ws.push(eng.item("window", title, (appName && appName !== title ? appName + "  ·  " : "") + "Workspace " + (w.workspaceLabel || w.workspace),
                                            entry && entry.icon ? entry.icon : (w.appId || ""), "", m, w.id));
            }
            ws.sort((a, b) => b.score - a.score);
            groups.push({ best: ws.length ? ws[0].score : 0, items: ws.slice(0, 3) });
            groups.sort((a, b) => b.best - a.best);
            for (let g = 0; g < groups.length; g++) out = out.concat(groups[g].items);
            if (eng.fileQuery === raw) {
                for (let i = 0; i < eng.fileHits.length; i++) {
                    let f = eng.fileHits[i];
                    out.push(eng.item("file", f.name, f.path, "", eng.fileIcon(f.name, f.isDir), 0, f.path));
                }
            }
            if (out.length === 0) out.push(eng.item("hint", "Nothing found", "Start with > to run it, ? to search the web, : for emoji", "", "󰍉", 0, ""));
        }

        eng.results = out;
        let sel = 0;
        if (prevKey) for (let i = 0; i < out.length; i++) if (out[i].kind + "|" + out[i].payload === prevKey) { sel = i; break; }
        eng.selected = out.length > 0 ? sel : -1;
        eng.actionsOpen = false;
        eng.actionIndex = 0;
        if (!keepSelection) eng.version++;
    }

    onQueryChanged: {
        eng.refresh();
        if (eng.query.trim().length >= 3) fileDebounce.restart();
    }

    function fileIcon(name, isDir) {
        if (isDir) return "󰉋";
        let ext = String(name).split(".").pop().toLowerCase();
        if (["png", "jpg", "jpeg", "webp", "gif", "svg"].indexOf(ext) !== -1) return "󰋩";
        if (["mp4", "mkv", "webm", "avi", "mov"].indexOf(ext) !== -1) return "󰕧";
        if (["mp3", "wav", "flac", "ogg", "m4a"].indexOf(ext) !== -1) return "󰎆";
        if (["zip", "tar", "gz", "xz", "7z", "rar"].indexOf(ext) !== -1) return "󰛫";
        if (ext === "pdf") return "󰈦";
        if (["js", "ts", "qml", "py", "sh", "rs", "c", "cpp", "json", "html", "css", "lua"].indexOf(ext) !== -1) return "󰅩";
        return "󰈙";
    }

    // ---- quick actions (the app's own, from its .desktop file) --------------------------------------------------
    function entryFor(it) {
        if (!it || it.kind !== "app") return null;
        return DesktopEntries.byId(it.payload);
    }
    function actionsFor(it) {
        let e = eng.entryFor(it);
        let out = [];
        if (e && e.actions) for (let i = 0; i < e.actions.length && out.length < 4; i++) out.push({ name: e.actions[i].name, index: i });
        return out;
    }
    function toggleActions() {
        if (eng.actions.length === 0) { eng.actionsOpen = false; return false; }
        eng.actionsOpen = !eng.actionsOpen;
        eng.actionIndex = 0;
        return true;
    }
    function runAction(j) {
        let it = eng.current;
        let e = eng.entryFor(it);
        if (!e || !e.actions || j < 0 || j >= e.actions.length) return;
        let a = e.actions[j];
        if (a.command && a.command.length) Quickshell.execDetached({ command: a.command, environment: AppMatcher.launchEnvironment });
        else if (typeof a.execute === "function") a.execute();
        Quickshell.execDetached(["serpantinum-core", "launcher", "log", it.name]);
        eng.launched(eng.selected);
        eng.closeRequested();
    }

    // ---- moving and starting ------------------------------------------------------------------------------------
    function move(d) {
        if (eng.actionsOpen) {
            eng.actionIndex = (eng.actionIndex + d + eng.actions.length) % eng.actions.length;
            return;
        }
        let n = eng.maxResults > 0 ? Math.min(eng.maxResults, eng.results.length) : eng.results.length;
        if (n === 0) return;
        eng.selected = (eng.selected + d + n) % n;
    }

    function activate(i) {
        if (eng.actionsOpen && i === undefined) { eng.runAction(eng.actions[eng.actionIndex].index); return; }
        let idx = i === undefined ? eng.selected : i;
        let it = eng.results[idx];
        if (!it || it.kind === "hint") return;
        eng.selected = idx;
        eng.launched(idx);
        switch (it.kind) {
        case "app": {
            let e = DesktopEntries.byId(it.payload);
            if (e) AppMatcher.launch(e);
            Quickshell.execDetached(["serpantinum-core", "launcher", "log", it.name]);
            break;
        }
        case "widget":
            Quickshell.execDetached(["serpantinum-core", "launcher", "log", it.payload]);
            eng.closeRequested();
            ShellRouter.open(it.payload, "", eng.screen);
            return;
        case "setting":
            eng.closeRequested();
            ShellRouter.embeddedSettings("open", it.payload, eng.screen);
            return;
        case "window": {
            let wins = WindowTracker.windows || [];
            for (let k = 0; k < wins.length; k++) if (wins[k].id === it.payload) { WindowTracker.focusWindow(wins[k]); break; }
            break;
        }
        case "file":
            Quickshell.execDetached({ command: ["xdg-open", it.payload], environment: AppMatcher.launchEnvironment });
            break;
        case "emoji":
        case "calc":
            Quickshell.execDetached(["wl-copy", "--", it.payload]);
            break;
        case "search":
            Quickshell.execDetached({ command: ["xdg-open", it.payload], environment: AppMatcher.launchEnvironment });
            break;
        case "command": {
            let term = eng.terminalCommand ? eng.terminalCommand.trim() : "";
            Quickshell.execDetached({ command: ["bash", "-c", term !== "" ? term + " " + it.payload : it.payload], environment: AppMatcher.launchEnvironment });
            break;
        }
        }
        eng.closeRequested();
    }

    function reset() {
        eng.query = "";
        eng.fileHits = [];
        eng.fileQuery = "";
        eng.loadApps();
        eng.refresh();
        if (!rankFetcher.running) rankFetcher.running = true;
    }
    onOpenChanged: if (eng.open) eng.reset()
}
