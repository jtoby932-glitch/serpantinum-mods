import QtQuick
import "../../"

// bar-styles "rail": barely there. A soft shade fades in from the screen edge, the workspaces are tiny dots with
// an accent line on the active one, the clock is thin, tall digits, and the icons only light up under the
// pointer. A hairline of accent runs along the inner edge.
Item {
    id: look
    property var bar
    BarData { id: d; bar: look.bar }
    readonly property bool serp: !!look.bar && look.bar.barWidgets !== "design"
    readonly property bool v: d.vertical
    readonly property bool far: d.position === "right" || d.position === "bottom"
    readonly property real th: look.v ? look.width : look.height
    readonly property real cell: Math.round(look.th * 0.7)
    readonly property real m: Math.round(Scaler.s(10))
    readonly property bool numbers: look.bar && look.bar.wsStyle === "numbers"

    // the shade, darkest at the screen edge
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: look.v ? Gradient.Horizontal : Gradient.Vertical
            GradientStop { position: 0; color: Qt.alpha(ThemeBackend.crust, look.far ? 0.0 : 0.9) }
            GradientStop { position: 1; color: Qt.alpha(ThemeBackend.crust, look.far ? 0.9 : 0.0) }
        }
    }
    // the hairline on the inner edge, brighter round the middle
    Rectangle {
        width: look.v ? 1 : parent.width
        height: look.v ? parent.height : 1
        x: look.v ? (look.far ? 0 : parent.width - 1) : 0
        y: look.v ? 0 : (look.far ? 0 : parent.height - 1)
        gradient: Gradient {
            orientation: look.v ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.alpha(ThemeBackend.mauve, 0.45) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    component Icon: Glyph {
        size: look.cell
        tint: ThemeBackend.subtext0
        hoverFill: "transparent"
        iconSize: Math.round(Scaler.s(15))
    }

    Grid {
        visible: !look.serp
        columns: look.v ? 1 : 100
        spacing: Math.round(Scaler.s(10))
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        x: look.v ? (look.th - width) / 2 : look.m
        y: look.v ? look.m : (look.th - height) / 2
        Icon { logo: true; tint: ThemeBackend.mauve; iconSize: Math.round(Scaler.s(17)); onPressed: b => d.open(b === Qt.RightButton ? "settings" : "launcher") }
        WsStrip { d: d; kind: "line"; numbers: look.numbers; cell: Math.round(Scaler.s(24)); cross: look.cell }
        Icon { visible: d.hasPlayer; icon: d.playing ? "󰏤" : "󰐊"; lit: d.playing; onPressed: b => b === Qt.LeftButton ? d.playPause() : d.open("music") }
    }

    Item {
        visible: !look.serp
        id: clock
        width: look.v ? look.th : clockG.implicitWidth
        height: look.v ? clockG.implicitHeight : look.th
        x: (look.width - width) / 2
        y: (look.height - height) / 2
        Grid {
            id: clockG
            anchors.centerIn: parent
            columns: look.v ? 1 : 100
            spacing: look.v ? Math.round(Scaler.s(-4)) : Math.round(Scaler.s(4))
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            Text { text: d.hh; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(look.v ? 20 : 15)); font.weight: Font.ExtraLight; color: ThemeBackend.text }
            Text { visible: !look.v; text: ":"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(15)); font.weight: Font.ExtraLight; color: ThemeBackend.mauve }
            Text { text: d.mm; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(look.v ? 20 : 15)); font.weight: Font.ExtraLight; color: ThemeBackend.mauve }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: d.open("calendar") }
    }

    Grid {
        visible: !look.serp
        columns: look.v ? 1 : 100
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        x: look.v ? (look.th - width) / 2 : look.width - width - look.m
        y: look.v ? look.height - height - look.m : (look.th - height) / 2
        TrayStrip { d: d; cell: look.cell; iconSize: Math.round(Scaler.s(15)) }
        Item { width: look.v ? 1 : Math.round(Scaler.s(6)); height: look.v ? Math.round(Scaler.s(6)) : 1 }
        Icon { text: d.kb; visible: d.kb !== ""; onPressed: d.nextKb() }
        Icon { icon: d.netIcon; onPressed: d.open("network", "wifi") }
        Icon { icon: d.btIcon; tint: d.btCount > 0 ? ThemeBackend.mauve : ThemeBackend.subtext0; onPressed: d.open("network", "bt") }
        Icon { icon: d.volIcon; onPressed: b => b === Qt.LeftButton ? d.open("volume") : d.toggleMute(); onWheel: dy => d.nudgeVolume(dy > 0 ? 5 : -5) }
        Icon { icon: d.batIcon; visible: d.hasBattery; onPressed: d.open("system") }
        Icon { icon: "󰐥"; visible: !d.hasBattery; tint: Qt.alpha(ThemeBackend.red, 0.8); hoverTint: ThemeBackend.red; onPressed: d.open("system") }
    }

    FacesLayout { anchors.fill: parent; visible: look.serp; bar: look.bar; chrome: "rail"; margin: look.m; across: look.th; gap: Math.round(Scaler.s(4)) }
}
