import QtQuick
import "../"

// island: one live activity in the hover view: icon, title, time or size, progress, and its buttons.
// a = { kind, icon, tone, title, sub, progress } (progress: 0..1 a bar, -1 a moving sheen, -2 none)
Item {
    id: ar
    property var a
    property color tc: ThemeBackend.mauve
    property var buttons: []          // [{ glyph | text, action, big }]
    signal acted(string action)
    function s(v) { return Math.round(Scaler.s(v)); }
    readonly property bool ok: ar.a !== undefined && ar.a !== null
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: ar.s(10)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: ar.s(34); height: width; radius: width / 2
            color: Qt.alpha(ar.tc, 0.18)
            Text {
                anchors.centerIn: parent; text: ar.ok ? ar.a.icon : ""
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: ar.s(16); color: ar.tc
                SequentialAnimation on opacity {
                    running: ar.ok && ar.a.tone === "red"; loops: Animation.Infinite
                    NumberAnimation { to: 0.35; duration: 700 }
                    NumberAnimation { to: 1; duration: 700 }
                }
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: ar.width - ar.s(44) - rowButtons.width - ar.s(10)
            spacing: ar.s(3)
            Row {
                width: parent.width
                spacing: ar.s(8)
                Text { width: Math.min(implicitWidth, parent.width - subT.implicitWidth - ar.s(8)); elide: Text.ElideRight; text: ar.ok ? ar.a.title : ""; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: ar.s(12); font.weight: Font.Bold; color: ThemeBackend.text }
                Text { id: subT; text: ar.ok ? ar.a.sub : ""; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: ar.s(11); font.weight: Font.Bold; color: ar.tc }
            }
            // a bar for the timer, a moving sheen for downloads (their full size is not known)
            Rectangle {
                id: track
                visible: ar.ok && ar.a.progress !== -2
                width: parent.width; height: ar.s(3); radius: height / 2; color: Qt.alpha(ar.tc, 0.18)
                clip: true
                Rectangle {
                    visible: ar.ok && ar.a.progress >= 0
                    height: parent.height; radius: height / 2; color: ar.tc
                    width: parent.width * (ar.ok && ar.a.progress >= 0 ? ar.a.progress : 0)
                    Behavior on width { NumberAnimation { duration: 900 } }
                }
                Rectangle {
                    id: sheen
                    visible: ar.ok && ar.a.progress === -1
                    height: parent.height; radius: height / 2; width: track.width * 0.3; color: ar.tc
                    NumberAnimation on x { from: -sheen.width; to: track.width; duration: 1400; loops: Animation.Infinite; running: sheen.visible }
                }
            }
        }
        Row {
            id: rowButtons
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: ar.buttons
                delegate: Item {
                    id: b
                    required property var modelData
                    readonly property bool big: !!modelData.big
                    readonly property string label: modelData.text || ""
                    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    width: ar.s(big ? 38 : 32); height: width
                    Rectangle { anchors.fill: parent; radius: width / 2; color: b.big ? ar.tc : (bm.containsMouse ? Qt.alpha(ar.tc, 0.18) : "transparent") }
                    Text {
                        anchors.centerIn: parent; text: b.label !== "" ? b.label : (b.modelData.glyph || "")
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: ar.s(b.label !== "" ? 12 : (b.big ? 17 : 15)); font.weight: b.label !== "" ? Font.Black : Font.Normal
                        color: b.big ? ThemeBackend.crust : (bm.containsMouse ? ar.tc : ThemeBackend.text)
                    }
                    MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ar.acted(b.modelData.action) }
                }
            }
        }
    }
}
