import QtQuick
import QtQuick.Layouts
import "../../"

// A design to pick on the Look pages (Super menu, Bar, Dock, Island): a little moving sketch, a name and a line
// about it. Clicking it writes `kind` to `key` through serp-settings. The sketch goes inside as children and
// can use `hovered` and `t` (0..2π, running while the pointer is over the card).
Rectangle {
    id: sc
    property var rootObj
    property var be
    property string key: ""
    property string kind: ""
    property string fallback: ""          // the key's default, so its card shows as chosen before anything is set
    property string title: ""
    property string description: ""
    default property alias sketch: mini.data
    readonly property alias mini: mini
    readonly property bool hovered: hov.hovered
    property real t: 0
    NumberAnimation on t { from: 0; to: Math.PI * 2; duration: 5000; loops: Animation.Infinite; running: sc.hovered }

    readonly property string current: sc.be ? String(sc.be.hv(sc.key, sc.fallback)) : ""
    readonly property bool selected: sc.current === sc.kind
    function s(v) { return sc.rootObj ? sc.rootObj.s(v) : v; }

    implicitHeight: col.implicitHeight + sc.s(24)
    radius: Math.min(ThemeBackend.borderRadius + sc.s(4), sc.s(18))
    color: hov.hovered ? Qt.alpha(ThemeBackend.surface1, 0.6) : Qt.alpha(ThemeBackend.surface0, 0.55)
    border.width: sc.selected ? Math.max(2, sc.s(2)) : 1
    border.color: sc.selected ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, hov.hovered ? 0.35 : 0.1)
    Behavior on color { ColorAnimation { duration: 160 } }

    ColumnLayout {
        id: col
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: sc.s(12)
        spacing: sc.s(10)
        Rectangle {
            id: mini
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(width * 9 / 16)
            radius: Math.min(ThemeBackend.borderRadius, sc.s(10))
            clip: true
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(ThemeBackend.mauve, 0.18) }
                GradientStop { position: 1; color: Qt.alpha(ThemeBackend.crust, 0.9) }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text { text: sc.title; font.family: ThemeBackend.fontFamily; font.pixelSize: sc.s(14); font.weight: Font.Bold; color: sc.selected ? ThemeBackend.mauve : ThemeBackend.text }
            Item { Layout.fillWidth: true }
            Text { visible: sc.selected; text: "󰄬"; font.family: "Symbols Nerd Font"; font.pixelSize: sc.s(14); color: ThemeBackend.mauve }
        }
        Text { Layout.fillWidth: true; text: sc.description; wrapMode: Text.WordWrap; font.family: ThemeBackend.fontFamily; font.pixelSize: sc.s(12); color: ThemeBackend.subtext0 }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: if (!sc.selected && sc.be) sc.be.set(sc.key, sc.kind) }
}
