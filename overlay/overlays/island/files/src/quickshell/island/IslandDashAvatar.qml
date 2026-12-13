import QtQuick
import Quickshell.Widgets
import "../"

// island dashboard: your picture in a circle (IslandDash.qml, the "You" tile)
ClippingRectangle {
    id: a
    property real sz: 56
    width: a.sz; height: a.sz; radius: a.sz / 2
    color: Qt.alpha(ThemeBackend.mauve, 0.2)
    Image {
        id: av
        anchors.fill: parent
        source: SystemInfo.avatarPath ? (String(SystemInfo.avatarPath).startsWith("file:") ? SystemInfo.avatarPath : "file://" + SystemInfo.avatarPath) : ""
        fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(Math.round(Scaler.s(160)), Math.round(Scaler.s(160)))
        visible: status === Image.Ready
    }
    Text { anchors.centerIn: parent; visible: !av.visible; text: "󰀄"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: a.sz * 0.45; color: ThemeBackend.mauve }
}
