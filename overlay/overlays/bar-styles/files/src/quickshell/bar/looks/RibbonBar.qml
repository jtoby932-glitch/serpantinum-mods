import QtQuick
import "../../"

// bar-styles "ribbon": the bar is a ribbon of the accent colour itself, edge to edge, with everything on it drawn
// dark: the workspaces as dark beads (the active one a dark pill with its number), a heavy clock with the date,
// the icons as dark glyphs that sit in a lighter bead under the pointer. A thin shadow line on the inner edge.
Item {
    id: look
    property var bar
    BarData { id: d; bar: look.bar }
    readonly property bool serp: !!look.bar && look.bar.barWidgets !== "design"
    readonly property bool v: d.vertical
    readonly property bool far: d.position === "right" || d.position === "bottom"
    readonly property real th: look.v ? look.width : look.height
    readonly property real cell: Math.round(look.th * 0.72)
    readonly property real m: Math.round(Scaler.s(8))
    readonly property color ink: ThemeBackend.crust
    readonly property bool numbers: look.bar && look.bar.wsStyle === "numbers"

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: look.v ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0; color: Qt.lighter(ThemeBackend.mauve, 1.08) }
            GradientStop { position: 0.5; color: ThemeBackend.mauve }
            GradientStop { position: 1; color: Qt.darker(ThemeBackend.mauve, 1.18) }
        }
    }
    // a slow sheen that sweeps along the ribbon now and then
    Item {
        anchors.fill: parent
        clip: true
        Rectangle {
            id: sheen
            readonly property real len: Math.round(Scaler.s(160))
            width: look.v ? parent.width : len
            height: look.v ? len : parent.height
            property real p: -0.3
            x: look.v ? 0 : p * look.width
            y: look.v ? p * look.height : 0
            gradient: Gradient {
                orientation: look.v ? Gradient.Vertical : Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.alpha("#ffffff", 0.22) }
                GradientStop { position: 1; color: "transparent" }
            }
            SequentialAnimation on p {
                loops: Animation.Infinite
                PauseAnimation { duration: 7000 }
                NumberAnimation { from: -0.3; to: 1.1; duration: 2600; easing.type: Easing.InOutSine }
            }
        }
    }
    // a dark seam on the inner edge
    Rectangle {
        width: look.v ? Math.round(Scaler.s(2)) : parent.width
        height: look.v ? parent.height : Math.round(Scaler.s(2))
        x: look.v ? (look.far ? 0 : parent.width - width) : 0
        y: look.v ? 0 : (look.far ? 0 : parent.height - height)
        color: Qt.alpha(look.ink, 0.35)
    }

    component Icon: Glyph {
        size: look.cell
        tint: Qt.alpha(look.ink, 0.85)
        hoverTint: look.ink
        hoverFill: Qt.alpha(ThemeBackend.text, 0.35)
        iconSize: Math.round(Scaler.s(15))
    }

    // workspaces: dark beads, the active one a dark pill
    component Beads: Item {
        id: wb
        readonly property real c: Math.round(Scaler.s(22))
        implicitWidth: look.v ? look.cell : wb.c * d.wsCount
        implicitHeight: look.v ? wb.c * d.wsCount : look.cell
        Rectangle {
            visible: d.wsActive >= 0
            readonly property real along: wb.c * 0.9
            readonly property real across: look.numbers ? wb.c * 0.9 : Math.round(Scaler.s(9))
            width: look.v ? across : along; height: look.v ? along : across
            radius: Math.min(width, height) / 2
            color: look.ink
            x: look.v ? (wb.width - width) / 2 : d.wsActive * wb.c + (wb.c - along) / 2
            y: look.v ? d.wsActive * wb.c + (wb.c - along) / 2 : (wb.height - height) / 2
            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
            Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
        }
        Repeater {
            model: d.wsCount
            delegate: Item {
                id: bc
                required property int index
                readonly property bool active: index === d.wsActive
                readonly property bool busy: d.wsBusy[index] === true
                x: look.v ? 0 : index * wb.c; y: look.v ? index * wb.c : 0
                width: look.v ? wb.width : wb.c; height: look.v ? wb.c : wb.height
                Rectangle {
                    visible: !look.numbers && !bc.active
                    anchors.centerIn: parent
                    width: Math.round(Scaler.s(bc.busy ? 7 : 5)); height: width; radius: width / 2
                    color: bc.busy ? Qt.alpha(look.ink, 0.75) : "transparent"
                    border.width: bc.busy ? 0 : 1.5; border.color: Qt.alpha(look.ink, 0.55)
                    scale: bm.containsMouse ? 1.4 : 1
                    Behavior on scale { NumberAnimation { duration: 140 } }
                }
                Text {
                    visible: look.numbers
                    anchors.centerIn: parent
                    text: String(bc.index + 1)
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(12)); font.weight: Font.Black
                    color: bc.active ? ThemeBackend.mauve : Qt.alpha(look.ink, bc.busy ? 0.9 : 0.5)
                }
                MouseArea {
                    id: bm
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: d.focusWs(bc.index)
                    onWheel: e => d.stepWs(e.angleDelta.y > 0 ? -1 : 1)
                }
            }
        }
    }

    Grid {
        visible: !look.serp
        columns: look.v ? 1 : 100
        spacing: Math.round(Scaler.s(8))
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        x: look.v ? (look.th - width) / 2 : look.m
        y: look.v ? look.m : (look.th - height) / 2
        Icon { logo: true; tint: look.ink; iconSize: Math.round(Scaler.s(18)); onPressed: b => d.open(b === Qt.RightButton ? "settings" : "launcher") }
        Beads {}
        Icon { visible: d.hasPlayer; icon: d.playing ? "󰏤" : "󰐊"; onPressed: b => b === Qt.LeftButton ? d.playPause() : d.open("music") }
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
            spacing: look.v ? Math.round(Scaler.s(-3)) : Math.round(Scaler.s(8))
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            Text { text: look.v ? d.hh : d.hh + ":" + d.mm; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(look.v ? 17 : 15)); font.weight: Font.Black; color: look.ink }
            Text { visible: look.v; text: d.mm; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(17)); font.weight: Font.Black; color: Qt.alpha(look.ink, 0.65) }
            Rectangle { visible: look.v; width: Math.round(Scaler.s(14)); height: Math.round(Scaler.s(2)); radius: 1; color: Qt.alpha(look.ink, 0.4) }
            Text { text: look.v ? Qt.formatDateTime(d.now, "dd") : d.dayShort + " " + d.dateShort; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(look.v ? 11 : 11)); font.weight: Font.Bold; color: Qt.alpha(look.ink, 0.7) }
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
        Icon { icon: d.btIcon; lit: d.btCount > 0; onPressed: d.open("network", "bt") }
        Icon { icon: d.volIcon; onPressed: b => b === Qt.LeftButton ? d.open("volume") : d.toggleMute(); onWheel: dy => d.nudgeVolume(dy > 0 ? 5 : -5) }
        Icon { icon: d.batIcon; visible: d.hasBattery; onPressed: d.open("system") }
        Icon { icon: "󰐥"; visible: !d.hasBattery; tint: look.ink; onPressed: d.open("system") }
    }

    FacesLayout { anchors.fill: parent; visible: look.serp; bar: look.bar; chrome: "ribbon"; margin: Math.round(Scaler.s(6)); across: look.th - Math.round(Scaler.s(8)); gap: Math.round(Scaler.s(6)) }
}
