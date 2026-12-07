import QtQuick
import "../../"

// bar-styles "neon": a heads-up display. A dark bar with a glowing accent edge and bracket corners at both ends,
// the workspaces as square segments (the active one lit and glowing), a digital clock with a blinking colon and
// a seconds sweep, and the icons in square chips that light up under the pointer.
Item {
    id: look
    property var bar
    BarData { id: d; bar: look.bar }
    readonly property bool serp: !!look.bar && look.bar.barWidgets !== "design"
    readonly property bool v: d.vertical
    readonly property bool far: d.position === "right" || d.position === "bottom"
    readonly property real th: look.v ? look.width : look.height
    readonly property real cell: Math.round(look.th * 0.68)
    readonly property real m: Math.round(Scaler.s(12))
    readonly property bool numbers: look.bar && look.bar.wsStyle === "numbers"

    Rectangle { anchors.fill: parent; color: Qt.alpha(ThemeBackend.crust, 0.94) }
    // the glowing inner edge: a wide soft band and a sharp line
    Rectangle {
        width: look.v ? Math.round(Scaler.s(10)) : parent.width
        height: look.v ? parent.height : Math.round(Scaler.s(10))
        x: look.v ? (look.far ? 0 : parent.width - width) : 0
        y: look.v ? 0 : (look.far ? 0 : parent.height - height)
        gradient: Gradient {
            orientation: look.v ? Gradient.Horizontal : Gradient.Vertical
            GradientStop { position: 0; color: Qt.alpha(ThemeBackend.mauve, look.far ? 0.35 : 0) }
            GradientStop { position: 1; color: Qt.alpha(ThemeBackend.mauve, look.far ? 0 : 0.35) }
        }
    }
    Rectangle {
        width: look.v ? Math.round(Scaler.s(1.5)) : parent.width
        height: look.v ? parent.height : Math.round(Scaler.s(1.5))
        x: look.v ? (look.far ? 0 : parent.width - width) : 0
        y: look.v ? 0 : (look.far ? 0 : parent.height - height)
        color: ThemeBackend.mauve
    }
    // a spark that runs along the lit edge
    Item {
        width: look.v ? Math.round(Scaler.s(6)) : parent.width
        height: look.v ? parent.height : Math.round(Scaler.s(6))
        x: look.v ? (look.far ? 0 : parent.width - width) : 0
        y: look.v ? 0 : (look.far ? 0 : parent.height - height)
        clip: true
        Rectangle {
            readonly property real len: Math.round(Scaler.s(90))
            property real p: -0.2
            width: look.v ? parent.width : len
            height: look.v ? len : parent.height
            x: look.v ? 0 : p * look.width
            y: look.v ? p * look.height : 0
            radius: Math.min(width, height) / 2
            gradient: Gradient {
                orientation: look.v ? Gradient.Vertical : Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.lighter(ThemeBackend.mauve, 1.5) }
                GradientStop { position: 1; color: "transparent" }
            }
            SequentialAnimation on p {
                loops: Animation.Infinite
                NumberAnimation { from: -0.2; to: 1.1; duration: 3200; easing.type: Easing.InOutQuad }
                PauseAnimation { duration: 4500 }
            }
        }
    }
    // bracket corners at both ends of the bar: a line across the bar with a short tick at each side
    Repeater {
        model: 2
        delegate: Item {
            id: br
            required property int index
            readonly property real arm: Math.round(Scaler.s(9))
            readonly property real t: Math.round(Scaler.s(2))
            readonly property real span: look.th - Math.round(Scaler.s(14))
            readonly property real gap: Math.round(Scaler.s(4))
            width: look.v ? span : arm
            height: look.v ? arm : span
            x: look.v ? (look.width - span) / 2 : (index === 0 ? gap : look.width - arm - gap)
            y: look.v ? (index === 0 ? gap : look.height - arm - gap) : (look.height - span) / 2
            Rectangle {
                width: look.v ? parent.width : br.t; height: look.v ? br.t : parent.height
                x: look.v ? 0 : (br.index === 0 ? 0 : parent.width - br.t)
                y: look.v ? (br.index === 0 ? 0 : parent.height - br.t) : 0
                color: ThemeBackend.mauve
            }
            Rectangle { width: look.v ? br.t : parent.width; height: look.v ? parent.height : br.t; color: Qt.alpha(ThemeBackend.mauve, 0.7) }
            Rectangle {
                width: look.v ? br.t : parent.width; height: look.v ? parent.height : br.t
                x: look.v ? parent.width - br.t : 0; y: look.v ? 0 : parent.height - br.t
                color: Qt.alpha(ThemeBackend.mauve, 0.7)
            }
        }
    }

    component Icon: Glyph {
        size: look.cell
        radius: Math.round(Scaler.s(5))
        tint: ThemeBackend.subtext0
        hoverTint: ThemeBackend.mauve
        hoverFill: Qt.alpha(ThemeBackend.mauve, 0.2)
        iconSize: Math.round(Scaler.s(15))
    }

    // workspaces: square segments
    component Segments: Item {
        id: sg
        readonly property real c: Math.round(Scaler.s(22))
        implicitWidth: look.v ? look.cell : sg.c * d.wsCount
        implicitHeight: look.v ? sg.c * d.wsCount : look.cell
        Repeater {
            model: d.wsCount
            delegate: Item {
                id: seg
                required property int index
                readonly property bool active: index === d.wsActive
                readonly property bool busy: d.wsBusy[index] === true
                x: look.v ? 0 : index * sg.c; y: look.v ? index * sg.c : 0
                width: look.v ? sg.width : sg.c; height: look.v ? sg.c : sg.height
                Rectangle {   // glow
                    visible: seg.active
                    anchors.centerIn: parent
                    width: Math.round(Scaler.s(24)); height: width; radius: Math.round(Scaler.s(7))
                    color: Qt.alpha(ThemeBackend.mauve, 0.25)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.round(Scaler.s(look.numbers ? 18 : 12)); height: width; radius: Math.round(Scaler.s(3))
                    color: seg.active ? ThemeBackend.mauve : (seg.busy ? Qt.alpha(ThemeBackend.mauve, 0.22) : "transparent")
                    border.width: 1; border.color: seg.active ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, sm.containsMouse ? 0.9 : 0.45)
                    rotation: look.numbers ? 0 : 45
                    scale: sm.containsMouse ? 1.15 : 1
                    Behavior on color { ColorAnimation { duration: 180 } }
                    Behavior on scale { NumberAnimation { duration: 140 } }
                    Text {
                        visible: look.numbers
                        anchors.centerIn: parent
                        text: String(seg.index + 1)
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(10)); font.weight: Font.Black
                        color: seg.active ? ThemeBackend.crust : (seg.busy ? ThemeBackend.text : Qt.alpha(ThemeBackend.text, 0.45))
                    }
                }
                MouseArea {
                    id: sm
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: d.focusWs(seg.index)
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
        x: look.v ? (look.th - width) / 2 : look.m + Math.round(Scaler.s(8))
        y: look.v ? look.m + Math.round(Scaler.s(8)) : (look.th - height) / 2
        Icon { logo: true; tint: ThemeBackend.mauve; iconSize: Math.round(Scaler.s(17)); onPressed: b => d.open(b === Qt.RightButton ? "settings" : "launcher") }
        Segments {}
        Icon { visible: d.hasPlayer; icon: d.playing ? "󰏤" : "󰐊"; lit: d.playing; onPressed: b => b === Qt.LeftButton ? d.playPause() : d.open("music") }
    }

    Item {
        visible: !look.serp
        id: clock
        width: look.v ? look.th : clockG.implicitWidth + Math.round(Scaler.s(16))
        height: look.v ? clockG.implicitHeight + Math.round(Scaler.s(14)) : look.th
        x: (look.width - width) / 2
        y: (look.height - height) / 2
        readonly property int sec: d.now.getSeconds()
        Grid {
            id: clockG
            anchors.centerIn: parent
            columns: look.v ? 1 : 100
            spacing: look.v ? Math.round(Scaler.s(-2)) : 0
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            Text { text: d.hh; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(16)); font.weight: Font.Black; color: ThemeBackend.text }
            Text {
                text: look.v ? "··" : ":"
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(16)); font.weight: Font.Black
                color: ThemeBackend.mauve
                opacity: clock.sec % 2 === 0 ? 1 : 0.25
                Behavior on opacity { NumberAnimation { duration: 250 } }
            }
            Text { text: d.mm; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(16)); font.weight: Font.Black; color: ThemeBackend.mauve }
        }
        // the seconds sweep
        Rectangle {
            readonly property real len: look.v ? look.th * 0.6 : clockG.implicitWidth
            x: look.v ? (parent.width - len) / 2 : (parent.width - len) / 2
            y: look.v ? parent.height - Math.round(Scaler.s(4)) : parent.height / 2 + Math.round(Scaler.s(12))
            width: len; height: Math.round(Scaler.s(2)); radius: 1
            color: Qt.alpha(ThemeBackend.mauve, 0.18)
            Rectangle { width: parent.width * (clock.sec / 59); height: parent.height; radius: 1; color: ThemeBackend.mauve; Behavior on width { NumberAnimation { duration: 300 } } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: d.open("calendar") }
    }

    Grid {
        visible: !look.serp
        columns: look.v ? 1 : 100
        spacing: Math.round(Scaler.s(2))
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        x: look.v ? (look.th - width) / 2 : look.width - width - look.m - Math.round(Scaler.s(8))
        y: look.v ? look.height - height - look.m - Math.round(Scaler.s(8)) : (look.th - height) / 2
        TrayStrip { d: d; cell: look.cell; iconSize: Math.round(Scaler.s(15)) }
        Rectangle { width: look.v ? Math.round(Scaler.s(14)) : 1; height: look.v ? 1 : Math.round(Scaler.s(14)); color: Qt.alpha(ThemeBackend.mauve, 0.4) }
        Icon { text: d.kb; visible: d.kb !== ""; onPressed: d.nextKb() }
        Icon { icon: d.netIcon; onPressed: d.open("network", "wifi") }
        Icon { icon: d.btIcon; tint: d.btCount > 0 ? ThemeBackend.mauve : ThemeBackend.subtext0; onPressed: d.open("network", "bt") }
        Icon { icon: d.volIcon; onPressed: b => b === Qt.LeftButton ? d.open("volume") : d.toggleMute(); onWheel: dy => d.nudgeVolume(dy > 0 ? 5 : -5) }
        Icon { icon: d.batIcon; visible: d.hasBattery; onPressed: d.open("system") }
        Icon { icon: "󰐥"; visible: !d.hasBattery; tint: Qt.alpha(ThemeBackend.red, 0.85); hoverTint: ThemeBackend.red; hoverFill: Qt.alpha(ThemeBackend.red, 0.18); onPressed: d.open("system") }
    }

    FacesLayout { anchors.fill: parent; visible: look.serp; bar: look.bar; chrome: "neon"; margin: Math.round(Scaler.s(30)); across: look.th - Math.round(Scaler.s(16)); gap: Math.round(Scaler.s(8)) }
}
