import QtQuick
import Quickshell
import Quickshell.Io

// Reads Serpantinum's wallpaper colours (matugen) and exposes them.
// Reads them as the menu opens and every 1.5 s while it is open (re-parsing only when the file changed),
// so a hidden menu costs nothing.
Scope {
    id: t

    // Fallback palette (dark purple), used until the real colours load.
    property color bg: "#16131c"
    property color surface: "#221e2a"
    property color surfaceHi: "#2e2838"
    property color border: "#3b3447"
    property color text: "#ece6f0"
    property color subtext: "#a99fb6"
    property color accent: "#cdb4f5"
    property color accentText: "#21182c"
    property color danger: "#f2a7a7"

    property string raw: ""
    property string source: ""

    readonly property string fontFamily: "JetBrainsMono Nerd Font"

    function pick(obj, keys) {
        for (let i = 0; i < keys.length; i++) {
            let v = obj[keys[i]];
            // Caelestia names its colours in camelCase (onPrimary, surfaceContainer, ...).
            if (v === undefined || v === null)
                v = obj[keys[i].replace(/_([a-z])/g, (m, c) => c.toUpperCase())];
            if (v === undefined || v === null)
                continue;
            if (typeof v === "object") {
                v = v.hex
                    || (v.default && (v.default.hex || v.default.color || v.default))
                    || (v.dark && (v.dark.hex || v.dark.color || v.dark))
                    || v.color || null;
            }
            if (typeof v !== "string")
                continue;
            v = v.trim();
            if (/^#?[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.test(v))
                return v.charAt(0) === "#" ? v : "#" + v;
        }
        return null;
    }

    function apply(text) {
        const s = (text || "").trim();
        if (s === "" || s === raw)
            return;
        raw = s;
        let j;
        try {
            j = JSON.parse(s);
        } catch (e) {
            return;
        }
        if (!j || typeof j !== "object")
            return;
        // Accept flat files and matugen's nested { colors: { ... } } output.
        if (j.colors && typeof j.colors === "object")
            j = Object.assign({}, j, j.colors);
        // Caelestia's scheme.json uses { colours: { ... } }.
        if (j.colours && typeof j.colours === "object")
            j = Object.assign({}, j, j.colours);

        const found = {};
        const set = (prop, keys) => {
            const c = pick(j, keys);
            if (c) {
                t[prop] = c;
                found[prop] = true;
            }
        };
        // Catppuccin-style names (what ilyamiro's shells use) first,
        // then Material You names as used by matugen.
        set("bg", ["base", "background", "surface", "surface_dim", "mantle"]);
        set("surface", ["surface0", "surface_container", "surface_container_low", "mantle"]);
        set("surfaceHi", ["surface1", "surface_container_high", "surface_container_highest", "surface_bright"]);
        set("border", ["surface2", "outline_variant", "overlay0", "outline"]);
        set("text", ["text", "on_surface", "on_background", "foreground"]);
        set("subtext", ["subtext0", "on_surface_variant", "subtext1", "overlay1"]);
        set("accent", ["mauve", "primary", "accent", "blue", "lavender"]);
        set("accentText", ["crust", "on_primary", "base"]);
        set("danger", ["red", "error", "maroon"]);

        // Fill in anything the file didn't provide from what it did.
        if (!found.surface)
            t.surface = Qt.lighter(t.bg, 1.35);
        if (!found.surfaceHi)
            t.surfaceHi = Qt.lighter(t.surface, 1.25);
        if (!found.border)
            t.border = Qt.lighter(t.surfaceHi, 1.2);
    }

    Process {
        id: reader
        command: ["sh", "-c",
            "for f in \"$SERP_HUB_COLORS\" "
            + "\"$HOME/.local/state/serpantinum/qs_matugen_colors.json\" "
            + "\"$HOME/.cache/serpantinum/qs_matugen_colors.json\" "
            + "\"$HOME/.config/serpantinum/colors.json\" "
            + "\"$HOME/.config/hypr/scripts/quickshell/qs_colors.json\"; do "
            + "[ -n \"$f\" ] && [ -s \"$f\" ] && exec cat \"$f\"; done"]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: t.apply(collector.text)
        }
    }

    // only while the menu is open (plus once at start and as it opens); a hidden menu needs no fresh colours
    property bool active: false
    onActiveChanged: if (active && !reader.running) reader.running = true
    Component.onCompleted: reader.running = true
    Timer {
        interval: 1500
        running: t.active
        repeat: true
        triggeredOnStart: false
        onTriggered: {
            if (!reader.running)
                reader.running = true;
        }
    }
}
