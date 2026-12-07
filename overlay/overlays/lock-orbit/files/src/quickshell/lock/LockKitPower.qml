import QtQuick
import "../"

// lock-styles: Sleep / Restart / Shut down for the LockKit styles. Restart and Shut down ask for a second click.
// `kit` is the LockKit; `fill`, `ink`, `round` let a style restyle it.
Rectangle {
    id: pw
    required property var kit
    property color fill: Qt.alpha(ThemeBackend.base, 0.6)
    property color ink: ThemeBackend.text
    property color accent: ThemeBackend.mauve
    property real round: 1                       // 0 = square corners (Signal)
    property string fontFamily: ThemeBackend.fontFamily
    property string armed: ""
    height: kit.s(52); width: row.implicitWidth + kit.s(12); radius: height / 2 * pw.round
    color: pw.fill
    border.width: kit.s(1); border.color: Qt.alpha(pw.ink, 0.1)
    Timer { id: disarm; interval: 3500; onTriggered: pw.armed = "" }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: kit.s(4)
        Repeater {
            model: [
                { act: "suspend", icon: "󰤄", label: "Sleep", confirm: false },
                { act: "reboot", icon: "󰜉", label: "Restart?", confirm: true },
                { act: "poweroff", icon: "󰐥", label: "Shut down?", confirm: true }
            ]
            delegate: Rectangle {
                id: pb
                required property var modelData
                readonly property bool armed: pw.armed === pb.modelData.act
                height: pw.kit.s(40)
                width: pb.armed ? lbl.implicitWidth + pw.kit.s(56) : pw.kit.s(40)
                Behavior on width { NumberAnimation { duration: pw.kit.dur(200); easing.type: Easing.OutCubic } }
                radius: height / 2 * pw.round
                color: pb.armed ? (pb.modelData.act === "poweroff" ? ThemeBackend.red : pw.accent)
                     : (ma.containsMouse ? Qt.alpha(pw.ink, 0.12) : "transparent")
                clip: true
                Row {
                    anchors.centerIn: parent
                    spacing: pw.kit.s(8)
                    Text { text: pb.modelData.icon; font.family: "Symbols Nerd Font"; font.pixelSize: pw.kit.s(19); anchors.verticalCenter: parent.verticalCenter
                           color: pb.armed ? ThemeBackend.crust : (pb.modelData.act === "poweroff" ? ThemeBackend.red : pw.ink) }
                    Text { id: lbl; visible: pb.armed; text: pb.modelData.label; font.family: pw.fontFamily; font.pixelSize: pw.kit.s(14); font.weight: Font.Bold; color: ThemeBackend.crust; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    enabled: !pw.kit.unlocking
                    onClicked: {
                        if (pb.modelData.confirm && !pb.armed) { pw.armed = pb.modelData.act; disarm.restart(); pw.kit.restoreFocus(); return; }
                        pw.armed = "";
                        pw.kit.power(pb.modelData.act);
                    }
                }
            }
        }
    }
}
