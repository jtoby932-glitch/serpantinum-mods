import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Keeps the hidden drop-down terminal hidden. When a panel that holds the keyboard (Settings, the launcher,
// this menu) closes, Hyprland hands focus back to the last focused window; if that was the drop-down
// terminal, focusing it opens its special workspace again. serp-dropterm writes a timestamp whenever
// you open it yourself; an opening without a fresh one is undone at once.
Scope {
    id: guard
    FileView {
        id: want
        path: "/run/user/" + (Quickshell.env("UID") || "1000") + "/serp-dropterm.want"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!event || event.name !== "activespecial") return;
            if (String(event.data).indexOf("special:dropterm") !== 0) return;
            want.reload();
            const t = Number(String(want.text() || "0").trim()) || 0;
            if (Date.now() - t > 1500)
                Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.workspace.toggle_special(\"dropterm\")"]);
        }
    }
}
