import QtQuick
import "../"

// island dashboard: the song's progress line with the times under it (IslandDash.qml, the Media tile)
Column {
    id: pr
    property real len: 0
    property real pos: 0
    property real k: 1                       // the dashboard's text scale
    function f(v) { return Math.max(8, Math.round(Scaler.s(v) * pr.k)); }
    spacing: Math.round(Scaler.s(3))
    Rectangle {
        width: parent.width; height: pr.f(4); radius: height / 2; color: Qt.alpha(ThemeBackend.text, 0.1)
        Rectangle { height: parent.height; radius: height / 2; color: ThemeBackend.mauve; width: pr.len > 0 ? parent.width * Math.max(0, Math.min(1, pr.pos / pr.len)) : 0 }
    }
    Item {
        width: parent.width; height: pr.f(12)
        Text { text: pr.len > 0 ? MprisController.formatTime(pr.pos) : ""; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: pr.f(9); color: ThemeBackend.overlay1 }
        Text { anchors.right: parent.right; text: pr.len > 0 ? MprisController.formatTime(pr.len) : ""; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: pr.f(9); color: ThemeBackend.overlay1 }
    }
}
