import QtQuick
import Quickshell.Widgets
import "../../"
import "../../reusables"

// bar-styles "glass": one floating slab of tinted glass with an accent glow at each end. The workspaces sit in a
// recessed track with a lens that glides to the active one, the clock is big and bold with a seconds line
// under it, the music shows its cover, and the volume has its own little level meter.
Item {
    id: look
    property var bar
    BarData { id: d; bar: look.bar }
    readonly property bool serp: !!look.bar && look.bar.barWidgets !== "design"
    readonly property bool v: d.vertical
    readonly property real th: look.v ? look.width : look.height
    readonly property real m: Math.round(Scaler.s(5))
    readonly property real across: look.th - look.m * 2
    readonly property real cell: Math.round(look.across * 0.8)
    readonly property real inset: Math.round(Scaler.s(8))
    readonly property bool numbers: look.bar && look.bar.wsStyle === "numbers"

    WallpaperBlur {
        standalone: true
        x: slab.x; y: slab.y; width: slab.width; height: slab.height
        radius: slab.radius
    }
    Rectangle {
        id: slab
        x: look.m; y: look.m
        width: look.width - look.m * 2
        height: look.height - look.m * 2
        radius: Math.round(Scaler.s(16))
        border.width: 1
        border.color: Qt.alpha(ThemeBackend.mauve, 0.38)
        gradient: Gradient {
            orientation: look.v ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.tint(Qt.alpha(ThemeBackend.base, 0.78), Qt.alpha(ThemeBackend.mauve, 0.22)) }
            GradientStop { position: 0.25; color: Qt.alpha(ThemeBackend.base, 0.7) }
            GradientStop { position: 0.75; color: Qt.alpha(ThemeBackend.base, 0.7) }
            GradientStop { position: 1.0; color: Qt.tint(Qt.alpha(ThemeBackend.base, 0.78), Qt.alpha(ThemeBackend.mauve, 0.14)) }
        }
        // a sheen along the lit side
        Rectangle {
            x: look.v ? Math.round(Scaler.s(3)) : parent.radius
            y: look.v ? parent.radius : Math.round(Scaler.s(3))
            width: look.v ? 1 : parent.width - parent.radius * 2
            height: look.v ? parent.height - parent.radius * 2 : 1
            color: Qt.alpha("#ffffff", 0.08)
        }
    }

    Grid {
        visible: !look.serp
        columns: look.v ? 1 : 100
        spacing: Math.round(Scaler.s(8))
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        x: look.v ? (look.th - width) / 2 : look.m + look.inset
        y: look.v ? look.m + look.inset : (look.th - height) / 2
        Glyph { size: look.cell; logo: true; tint: ThemeBackend.mauve; iconSize: Math.round(Scaler.s(18)); radius: Math.round(Scaler.s(9)); onPressed: b => d.open(b === Qt.RightButton ? "settings" : "launcher") }
        Rectangle {
            width: look.v ? look.cell : ws.implicitWidth + Math.round(Scaler.s(6))
            height: look.v ? ws.implicitHeight + Math.round(Scaler.s(6)) : look.cell
            radius: Math.round(Scaler.s(10))
            color: Qt.alpha(ThemeBackend.crust, 0.55)
            border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.12)
            WsStrip { id: ws; anchors.centerIn: parent; d: d; kind: "lens"; numbers: look.numbers; cell: Math.round(Scaler.s(26)); cross: look.cell - Math.round(Scaler.s(6)) }
        }
        Item {
            visible: d.hasPlayer
            width: look.cell; height: look.cell
            ClippingRectangle {
                id: cover
                anchors.fill: parent
                radius: Math.round(Scaler.s(9))
                color: Qt.alpha(ThemeBackend.mauve, 0.25)
                Image { anchors.fill: parent; source: d.art; fillMode: Image.PreserveAspectCrop; visible: d.art !== "" }
                Rectangle { anchors.fill: parent; color: Qt.alpha(ThemeBackend.crust, coverMa.containsMouse || !d.playing ? 0.55 : 0) ; Behavior on color { ColorAnimation { duration: 140 } } }
                Text { anchors.centerIn: parent; visible: coverMa.containsMouse || !d.playing || d.art === ""; text: d.playing ? "󰏤" : "󰐊"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(15)); color: ThemeBackend.text }
            }
            // progress along the bottom of the cover
            Rectangle { anchors.bottom: parent.bottom; x: Math.round(Scaler.s(4)); height: Math.round(Scaler.s(2)); radius: 1; width: (parent.width - Math.round(Scaler.s(8))) * d.progress; color: ThemeBackend.mauve }
            MouseArea { id: coverMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => m.button === Qt.LeftButton ? d.playPause() : d.open("music") }
        }
    }

    Item {
        visible: !look.serp
        width: look.v ? look.across : clockG.implicitWidth + Math.round(Scaler.s(8))
        height: look.v ? clockG.implicitHeight + Math.round(Scaler.s(8)) : look.across
        x: (look.width - width) / 2
        y: (look.height - height) / 2
        Grid {
            id: clockG
            anchors.centerIn: parent
            columns: look.v ? 1 : 100
            spacing: look.v ? Math.round(Scaler.s(3)) : Math.round(Scaler.s(6))
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            Text { text: look.v ? d.hh : d.hh + ":" + d.mm; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(look.v ? 19 : 16)); font.weight: Font.Black; color: ThemeBackend.text; lineHeight: look.v ? 0.8 : 1 }
            Text { visible: look.v; lineHeight: 0.8; text: d.mm; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(19)); font.weight: Font.Black; color: ThemeBackend.mauve }
            // the seconds line
            Item {
                width: look.v ? look.cell * 0.7 : Math.round(Scaler.s(3))
                height: look.v ? Math.round(Scaler.s(3)) : look.cell * 0.7
                Rectangle { anchors.fill: parent; radius: 1; color: Qt.alpha(ThemeBackend.mauve, 0.18) }
                Rectangle {
                    radius: 1; color: ThemeBackend.mauve
                    readonly property real f: d.now.getSeconds() / 59
                    width: look.v ? parent.width * f : parent.width
                    height: look.v ? parent.height : parent.height * f
                    y: look.v ? 0 : parent.height - height
                    Behavior on width { NumberAnimation { duration: 400 } }
                    Behavior on height { NumberAnimation { duration: 400 } }
                }
            }
            Text { text: look.v ? d.dateShort.split(" ")[0] + "\n" + d.dateShort.split(" ")[1] : d.dayShort + " " + d.dateShort; horizontalAlignment: Text.AlignHCenter; lineHeight: 1.0; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(10)); font.weight: Font.Bold; color: ThemeBackend.subtext0 }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: d.open("calendar") }
    }

    Grid {
        visible: !look.serp
        columns: look.v ? 1 : 100
        spacing: Math.round(Scaler.s(2))
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        x: look.v ? (look.th - width) / 2 : look.width - width - look.m - look.inset
        y: look.v ? look.height - height - look.m - look.inset : (look.th - height) / 2
        TrayStrip { d: d; cell: look.cell }
        Rectangle { width: look.v ? look.cell * 0.5 : 1; height: look.v ? 1 : look.cell * 0.5; color: Qt.alpha(ThemeBackend.mauve, 0.3) }
        Glyph { size: look.cell; radius: Math.round(Scaler.s(9)); text: d.kb; visible: d.kb !== ""; onPressed: d.nextKb() }
        Glyph { size: look.cell; radius: Math.round(Scaler.s(9)); icon: d.netIcon; tint: d.netUp ? ThemeBackend.text : ThemeBackend.overlay1; onPressed: d.open("network", "wifi") }
        Glyph { size: look.cell; radius: Math.round(Scaler.s(9)); icon: d.btIcon; tint: d.btCount > 0 ? ThemeBackend.mauve : ThemeBackend.text; onPressed: d.open("network", "bt") }
        Glyph {
            id: volG
            size: look.cell; radius: Math.round(Scaler.s(9)); icon: d.volIcon; tint: d.muted ? ThemeBackend.overlay1 : ThemeBackend.text
            onPressed: b => b === Qt.LeftButton ? d.open("volume") : d.toggleMute()
            onWheel: dy => d.nudgeVolume(dy > 0 ? 5 : -5)
            // the level meter along the glyph
            Rectangle {
                x: look.v ? (parent.width - width) / 2 : parent.width - Math.round(Scaler.s(3))
                y: look.v ? parent.height - Math.round(Scaler.s(3)) : (parent.height - height) / 2
                width: look.v ? parent.width * 0.6 : Math.round(Scaler.s(2))
                height: look.v ? Math.round(Scaler.s(2)) : parent.height * 0.6
                radius: 1; color: Qt.alpha(ThemeBackend.mauve, 0.18)
                Rectangle {
                    radius: 1; color: d.muted ? ThemeBackend.overlay1 : ThemeBackend.mauve
                    width: look.v ? parent.width * Math.min(1, d.volume / 100) : parent.width
                    height: look.v ? parent.height : parent.height * Math.min(1, d.volume / 100)
                    y: look.v ? 0 : parent.height - height
                    Behavior on width { NumberAnimation { duration: 160 } }
                    Behavior on height { NumberAnimation { duration: 160 } }
                }
            }
        }
        Glyph { size: look.cell; radius: Math.round(Scaler.s(9)); icon: d.batIcon; visible: d.hasBattery; tint: d.battery < 15 && !d.charging ? ThemeBackend.red : ThemeBackend.text; onPressed: d.open("system") }
        Glyph { size: look.cell; radius: Math.round(Scaler.s(9)); icon: "󰐥"; visible: !d.hasBattery; tint: ThemeBackend.red; hoverTint: ThemeBackend.red; hoverFill: Qt.alpha(ThemeBackend.red, 0.16); onPressed: d.open("system") }
    }

    FacesLayout { anchors.fill: parent; visible: look.serp; bar: look.bar; chrome: "glass"; margin: look.m + look.inset; across: look.across; gap: Math.round(Scaler.s(2)) }
}
