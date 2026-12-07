import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// A compact now-playing card for the Super menu looks: cover, title, artist, a progress line and
// previous / play-pause / next. Hidden when nothing is playing or paused.
Item {
    id: np
    property var theme
    property bool live: true                 // only tick the progress while the menu is open
    readonly property var player: {
        const ps = Mpris.players.values;
        let best = null;
        for (let i = 0; i < ps.length; i++) {
            const p = ps[i];
            if (!p || !p.trackTitle) continue;
            if (p.isPlaying) return p;
            if (!best) best = p;
        }
        return best;
    }
    readonly property bool has: !!np.player
    implicitHeight: 92
    visible: np.has
    property real pos: 0
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: np.live && np.has && np.visible
        onTriggered: { if (np.player) { np.player.positionChanged(); np.pos = np.player.position; } }
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Qt.rgba(np.theme.surface.r, np.theme.surface.g, np.theme.surface.b, 0.85)
        border.width: 1
        border.color: Qt.rgba(np.theme.accent.r, np.theme.accent.g, np.theme.accent.b, 0.18)

        Rectangle {
            id: art
            x: 12; anchors.verticalCenter: parent.verticalCenter
            width: 68; height: 68; radius: 12
            color: np.theme.surfaceHi
            clip: true
            Image {
                anchors.fill: parent
                source: np.player ? (np.player.trackArtUrl || "") : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 136; sourceSize.height: 136
                layer.enabled: true
            }
            Text {
                anchors.centerIn: parent
                visible: !np.player || !np.player.trackArtUrl
                text: ""; font.family: np.theme.fontFamily; font.pixelSize: 24
                color: np.theme.accent
            }
        }
        Column {
            anchors.left: art.right; anchors.leftMargin: 14
            anchors.right: controls.left; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                width: parent.width; elide: Text.ElideRight
                text: np.player ? np.player.trackTitle : ""
                font.family: np.theme.fontFamily; font.pixelSize: 14; font.weight: Font.Bold
                color: np.theme.text
            }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: np.player ? (np.player.trackArtist || "") : ""
                font.family: np.theme.fontFamily; font.pixelSize: 12
                color: np.theme.subtext
            }
            Item { width: 1; height: 6 }
            Rectangle {
                width: parent.width; height: 3; radius: 2
                color: Qt.rgba(np.theme.text.r, np.theme.text.g, np.theme.text.b, 0.12)
                Rectangle {
                    height: parent.height; radius: 2
                    width: parent.width * ((np.player && np.player.length > 0) ? Math.min(1, np.pos / np.player.length) : 0)
                    color: np.theme.accent
                    Behavior on width { NumberAnimation { duration: 900 } }
                }
            }
        }
        Row {
            id: controls
            anchors.right: parent.right; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: [
                    { g: "󰒮", a: "prev" },
                    { g: np.player && np.player.isPlaying ? "󰏤" : "󰐊", a: "play" },
                    { g: "󰒭", a: "next" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    width: modelData.a === "play" ? 38 : 30; height: width; radius: width / 2
                    color: modelData.a === "play" ? np.theme.accent : (btn.containsMouse ? np.theme.surfaceHi : "transparent")
                    scale: btn.pressed ? 0.88 : 1
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    Text {
                        anchors.centerIn: parent
                        text: modelData.g; font.family: np.theme.fontFamily; font.pixelSize: modelData.a === "play" ? 18 : 16
                        color: modelData.a === "play" ? np.theme.accentText : np.theme.text
                    }
                    MouseArea {
                        id: btn
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!np.player) return;
                            if (modelData.a === "prev") np.player.previous();
                            else if (modelData.a === "next") np.player.next();
                            else np.player.togglePlaying();
                        }
                    }
                }
            }
        }
    }
}
