import QtQuick
import Quickshell
import Quickshell.Hyprland

// serp: is the desktop hidden right now? True with a tiled window on the focused workspace (the tiling
// layout fills the screen) or a fullscreen one; floating windows leave the desktop showing. Desktop
// widgets use it to stop work nobody can see. Re-checked shortly after windows come, go or move.
Item {
    id: cover
    property bool covered: false
    function check() {
        const ws = Hyprland.focusedWorkspace;
        let c = false;
        if (ws) {
            if (ws.hasFullscreen) c = true;
            const tl = ws.toplevels ? ws.toplevels.values : [];
            for (let i = 0; i < tl.length && !c; i++) {
                const o = tl[i].lastIpcObject;
                if (o && o.floating === false && o.hidden !== true) c = true;
            }
        }
        cover.covered = c;
    }
    Timer { id: soon; interval: 160; onTriggered: { Hyprland.refreshToplevels(); later.restart(); } }
    Timer { id: later; interval: 140; onTriggered: cover.check() }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event ? event.name : "";
            if (n === "openwindow" || n === "closewindow" || n === "changefloatingmode" || n === "movewindowv2"
                || n === "workspacev2" || n === "fullscreen" || n === "focusedmonv2" || n === "activespecialv2")
                soon.restart();
        }
    }
    Component.onCompleted: soon.restart()
}
