import QtQuick
import Quickshell
import Quickshell.Io

// launcher-styles: which launcher to use. look.launcher_style in ~/.config/serp-settings/hypr.ini:
// prism | orbit | carousel | signal | classic (Serpantinum's own). A style that fails to load sets `failed`, and the classic
// launcher takes over until the shell reloads, so there is always a working launcher.
Scope {
    id: w
    readonly property var known: ["prism", "orbit", "carousel", "signal"]
    property string style: "prism"
    property string anim: "full"       // full | calm | off
    property bool dim: true
    property bool wasd: true           // Alt + W A S D move the selection (look.nav_wasd)
    property bool failed: false
    readonly property bool classic: w.failed || w.known.indexOf(w.style) < 0

    function read() {
        let t = String(ini.text() || "");
        let g = (k, d) => { let m = t.match(new RegExp("^look\\." + k + "=(.*)$", "m")); return m ? m[1].trim() : d; };
        w.style = g("launcher_style", "prism");
        w.anim = g("launcher_anim", "full");
        w.dim = g("launcher_dim", "true") !== "false";
        w.wasd = g("nav_wasd", "true") !== "false";
    }
    onStyleChanged: w.failed = false

    FileView {
        id: ini
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onTextChanged: w.read()
    }
    Component.onCompleted: w.read()
}
