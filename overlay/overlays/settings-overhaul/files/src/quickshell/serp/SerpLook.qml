pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// settings-overhaul: look.* values from ~/.config/serp-settings/hypr.ini that many small components need,
// read once here instead of in every row.
Singleton {
    id: look
    // look.settings_rows: grouped (one panel per section, thin dividers) | cards (every row its own card)
    property string settingsRows: "grouped"
    readonly property bool groupedRows: settingsRows === "grouped"
    // look.settings_cards: compact (style pictures 3 across) | large (2 across, the earlier size)
    property string settingsCards: "compact"
    readonly property int lookCols: settingsCards === "large" ? 2 : 3
    // look.popup_motion: glide (default) | classic: how Settings and the bar's panels open and close (Main.qml)
    property string popupMotion: "glide"
    // look.launcher_classic: refined (default: search box with an icon, tinted selection) | original
    property bool launcherRefined: true
    // look.finish: refined (default: crisp hairline edges with a top light, smoother selection) | original
    property bool finishRefined: true

    // the newest change time of the Settings page folders. Patches land by atomic rename, which bumps the folder's
    // time, so GuidePopup's search cache (keyed on the Serpantinum version) also rebuilds when pages are patched.
    property string guideStamp: ""
    Process {
        running: true
        command: ["sh", "-c", "find \"$1\" -maxdepth 2 -type d -printf '%T@\\n' | sort -n | tail -1 | cut -d. -f1", "_",
                  Quickshell.shellDir + "/guide"]
        stdout: StdioCollector { onStreamFinished: look.guideStamp = this.text.trim() }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let m = text().match(/^look\.settings_rows=(.*)$/m);
            look.settingsRows = m && m[1].trim() === "cards" ? "cards" : "grouped";
            let c = text().match(/^look\.settings_cards=(.*)$/m);
            look.settingsCards = c && c[1].trim() === "large" ? "large" : "compact";
            let pm = text().match(/^look\.popup_motion=(.*)$/m);
            look.popupMotion = pm && pm[1].trim() === "classic" ? "classic" : "glide";
            look.launcherRefined = !/^look\.launcher_classic=original\s*$/m.test(text());
            look.finishRefined = !/^look\.finish=original\s*$/m.test(text());
        }
    }
}
