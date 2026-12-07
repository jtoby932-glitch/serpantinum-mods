import QtQuick
import QtQuick.Effects
import "../"

// lock-styles: the music on a LockKit style: the cover, title, artist and previous / play / next.
// Hidden when nothing plays or look.lock_media is off. `round` 0 gives square corners.
Rectangle {
    id: md
    required property var kit
    property color fill: Qt.alpha(ThemeBackend.base, 0.6)
    property color ink: ThemeBackend.text
    property color sub: ThemeBackend.subtext0
    property color accent: ThemeBackend.mauve
    property real round: 1
    property string fontFamily: ThemeBackend.fontFamily
    readonly property var player: MprisController.activePlayer
    readonly property bool has: md.kit.showMedia && md.player !== null && MprisController.trackTitle !== ""
    visible: md.has
    width: kit.s(380); height: kit.s(76)
    radius: Math.min(height / 2, kit.s(22)) * md.round
    color: md.fill
    border.width: kit.s(1); border.color: Qt.alpha(md.ink, 0.1)
    Rectangle {
        id: art
        x: md.kit.s(10); anchors.verticalCenter: parent.verticalCenter
        width: md.height - md.kit.s(20); height: width
        radius: Math.min(width / 2, md.kit.s(14)) * md.round
        color: Qt.alpha(md.accent, 0.25)
        clip: true
        Image { id: cov; anchors.fill: parent; source: MprisController.currentArtUrl || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: md.kit.s(140); visible: false }
        Rectangle { id: msk; anchors.fill: parent; radius: parent.radius; visible: false; layer.enabled: true }
        MultiEffect { anchors.fill: parent; source: cov; maskEnabled: true; maskSource: msk; visible: cov.status === Image.Ready }
        Text { anchors.centerIn: parent; visible: cov.status !== Image.Ready; text: "󰎆"; font.family: "Symbols Nerd Font"; font.pixelSize: md.kit.s(22); color: md.accent }
    }
    Column {
        anchors.left: art.right; anchors.leftMargin: md.kit.s(12)
        anchors.right: ctl.left; anchors.rightMargin: md.kit.s(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: md.kit.s(2)
        Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackTitle; font.family: md.fontFamily; font.pixelSize: md.kit.s(15); font.weight: Font.Bold; color: md.ink }
        Text { width: parent.width; elide: Text.ElideRight; text: MprisController.trackArtist; font.family: md.fontFamily; font.pixelSize: md.kit.s(12); color: md.sub }
    }
    Row {
        id: ctl
        anchors.right: parent.right; anchors.rightMargin: md.kit.s(12)
        anchors.verticalCenter: parent.verticalCenter
        spacing: md.kit.s(2)
        Repeater {
            model: [{ act: "prev", icon: "󰒮" }, { act: "play", icon: MprisController.isPlaying ? "󰏤" : "󰐊" }, { act: "next", icon: "󰒭" }]
            delegate: Rectangle {
                id: b
                required property var modelData
                width: b.modelData.act === "play" ? md.kit.s(42) : md.kit.s(34); height: width
                anchors.verticalCenter: parent.verticalCenter
                radius: width / 2 * md.round
                color: b.modelData.act === "play" ? md.accent : (bm.containsMouse ? Qt.alpha(md.ink, 0.12) : "transparent")
                Text { anchors.centerIn: parent; text: b.modelData.icon; font.family: "Symbols Nerd Font"; font.pixelSize: md.kit.s(17); color: b.modelData.act === "play" ? ThemeBackend.crust : md.ink }
                MouseArea {
                    id: bm
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        md.kit.restoreFocus();
                        let p = md.player; if (!p) return;
                        if (b.modelData.act === "play") p.togglePlaying();
                        else if (b.modelData.act === "next") p.next();
                        else p.previous();
                    }
                }
            }
        }
    }
}
