import QtQuick
import "../../"

// bar-styles: the workspaces for the bar designs. One cell per workspace and a highlight that slides to the
// active one. kind: "pill" (dots, the active one stretches into a pill), "line" (tiny dots, the active one is
// an accent line) or "lens" (a rounded square behind the active one). numbers: show 1 2 3… in place of dots.
Item {
    id: w
    property var d
    property bool vertical: d ? d.vertical : false
    property real cell: Math.round(Scaler.s(26))
    property real cross: Math.round(Scaler.s(26))
    property string kind: "pill"
    property bool numbers: false
    readonly property int n: d ? d.wsCount : 0
    readonly property int act: d ? d.wsActive : -1
    implicitWidth: w.vertical ? w.cross : w.cell * w.n
    implicitHeight: w.vertical ? w.cell * w.n : w.cross

    // the highlight
    Rectangle {
        visible: w.act >= 0
        readonly property real along: w.kind === "pill" ? (w.numbers ? w.cell * 0.86 : w.cell * 0.82) : w.kind === "line" ? w.cell * 0.62 : w.cell * 0.86
        readonly property real across: w.kind === "pill" ? (w.numbers ? w.cell * 0.86 : Math.round(Scaler.s(8))) : w.kind === "line" ? Math.round(Scaler.s(3)) : w.cell * 0.86
        width: w.vertical ? across : along
        height: w.vertical ? along : across
        radius: w.kind === "lens" ? Math.round(Scaler.s(8)) : Math.min(width, height) / 2
        color: w.kind === "lens" ? Qt.alpha(ThemeBackend.mauve, 0.22) : ThemeBackend.mauve
        border.width: w.kind === "lens" ? 1 : 0
        border.color: Qt.alpha(ThemeBackend.mauve, 0.6)
        readonly property real pos: w.act * w.cell + (w.cell - along) / 2
        x: w.vertical ? (w.kind === "line" ? 0 : (w.width - width) / 2) : pos
        y: w.vertical ? pos : (w.kind === "line" ? w.height - height : (w.height - height) / 2)
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
    }

    Repeater {
        model: w.n
        delegate: Item {
            id: c
            required property int index
            readonly property bool active: index === w.act
            readonly property bool busy: w.d && w.d.wsBusy[index] === true
            x: w.vertical ? 0 : index * w.cell
            y: w.vertical ? index * w.cell : 0
            width: w.vertical ? w.cross : w.cell
            height: w.vertical ? w.cell : w.cross

            Rectangle {
                visible: !w.numbers && !(c.active && w.kind === "pill")
                anchors.centerIn: parent
                readonly property real dot: w.kind === "line" ? Math.round(Scaler.s(c.busy ? 6 : 4)) : Math.round(Scaler.s(c.busy ? 8 : 6))
                width: dot; height: dot; radius: dot / 2
                color: c.active ? ThemeBackend.mauve : (c.busy ? Qt.alpha(ThemeBackend.text, 0.75) : "transparent")
                border.width: c.busy || c.active ? 0 : 1
                border.color: Qt.alpha(ThemeBackend.text, 0.35)
                scale: ma.containsMouse ? 1.35 : 1
                Behavior on scale { NumberAnimation { duration: 140 } }
            }
            Text {
                visible: w.numbers
                anchors.centerIn: parent
                text: String(c.index + 1)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: Math.round(Scaler.s(12))
                font.weight: c.active ? Font.Black : Font.Bold
                color: c.active ? (w.kind === "pill" ? ThemeBackend.crust : ThemeBackend.mauve) : (c.busy ? ThemeBackend.text : Qt.alpha(ThemeBackend.text, 0.35))
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: w.d.focusWs(c.index)
                onWheel: e => w.d.stepWs(e.angleDelta.y > 0 ? -1 : 1)
            }
        }
    }
}
