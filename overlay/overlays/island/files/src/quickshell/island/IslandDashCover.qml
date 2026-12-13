import QtQuick
import Quickshell.Widgets
import "../"

// island dashboard: the album cover with rounded corners (IslandDash.qml, the Media tile); click it for the music panel
ClippingRectangle {
    radius: Math.round(Scaler.s(14))
    color: Qt.alpha(ThemeBackend.mauve, 0.15)
    Image { id: ci; anchors.fill: parent; source: MprisController.artUrl || MprisController.currentArtUrl || ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(Math.round(Scaler.s(320)), Math.round(Scaler.s(320))); visible: status === Image.Ready }
    Text { anchors.centerIn: parent; visible: !ci.visible; text: "󰝚"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: parent.width * 0.32; color: ThemeBackend.mauve }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellRouter.toggle("music", "") }
}
