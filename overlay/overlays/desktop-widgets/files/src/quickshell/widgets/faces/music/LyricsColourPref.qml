import QtQuick
import Quickshell
import Quickshell.Io

// desktop-widgets: look.lyrics_colour in ~/.config/serp-settings/hypr.ini (Settings > Theme > Colours > Lyrics colour):
// "album" lights the current lyric line in a colour taken from the album cover, "wallpaper" in your accent colour,
// which comes from the wallpaper.
Item {
    id: pref
    visible: false
    property string mode: "album"
    readonly property bool wallpaper: pref.mode === "wallpaper"
    FileView {
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let m = text().match(/^look\.lyrics_colour=(.*)$/m);
            pref.mode = m && m[1].trim() === "wallpaper" ? "wallpaper" : "album";
        }
    }
}
