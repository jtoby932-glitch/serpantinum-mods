import QtQuick
import Quickshell.Widgets
import "../../"
import "../../reusables"

// bar-styles "islands": no bar at all, just floating rounded islands: menu + workspaces at the start, the music
// (when something plays) under that, the clock in the middle and the tray + status at the end. They float in
// one after another when the shell starts.
Item {
    id: look
    property var bar
    BarData { id: d; bar: look.bar }
    readonly property bool v: d.vertical
    readonly property real th: look.v ? look.width : look.height
    readonly property real m: Math.round(Scaler.s(6))
    readonly property real across: look.th - look.m * 2
    readonly property real pad: Math.round(Scaler.s(6))
    readonly property real gap: Math.round(Scaler.s(8))
    readonly property real cell: Math.round(look.across * 0.86)
    readonly property bool numbers: look.bar && look.bar.wsStyle === "numbers"
    readonly property bool serp: !!look.bar && look.bar.barWidgets !== "design"

    property real intro: 0
    NumberAnimation on intro { from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
    function rise(k) { return Math.max(0, Math.min(1, look.intro * 2.2 - k * 0.35)); }

    component Island: Rectangle {
        id: isl
        property real k: 0
        WallpaperBlur { z: -1; anchors.fill: parent; radius: isl.radius; standalone: true }
        radius: Math.min(width, height) / 2
        color: Qt.alpha(ThemeBackend.base, 0.72)
        border.width: 1
        border.color: Qt.alpha(ThemeBackend.mauve, 0.28)
        opacity: k
        scale: 0.7 + 0.3 * k
    }

    // start: menu + workspaces, then music
    Grid {
        id: startG
        visible: !look.serp
        columns: look.v ? 1 : 100
        spacing: look.gap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        x: look.m; y: look.m
        Island {
            k: look.rise(0)
            width: look.v ? look.across : c1.implicitWidth + look.pad * 2
            height: look.v ? c1.implicitHeight + look.pad * 2 : look.across
            Grid {
                id: c1
                anchors.centerIn: parent
                columns: look.v ? 1 : 100
                spacing: Math.round(Scaler.s(4))
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter
                Glyph {
                    size: look.cell; logo: true; iconSize: Math.round(Scaler.s(17))
                    tint: ThemeBackend.mauve
                    onPressed: b => d.open(b === Qt.RightButton ? "settings" : "launcher")
                }
                Rectangle { width: look.v ? look.cell * 0.5 : 1; height: look.v ? 1 : look.cell * 0.5; color: Qt.alpha(ThemeBackend.mauve, 0.3) }
                WsStrip { d: d; kind: "pill"; numbers: look.numbers; cell: Math.round(Scaler.s(26)); cross: look.cell }
            }
        }
        Island {
            k: look.rise(1)
            visible: d.hasPlayer
            width: look.v ? look.across : look.across + mediaTxt.width + look.pad
            height: look.across
            ClippingRectangle {
                id: artBox
                x: (look.across - width) / 2; anchors.verticalCenter: parent.verticalCenter
                width: look.across - look.pad; height: width; radius: width / 2
                color: Qt.alpha(ThemeBackend.mauve, 0.25)
                Image { anchors.fill: parent; source: d.art; fillMode: Image.PreserveAspectCrop; visible: d.art !== ""; opacity: d.playing ? 1 : 0.45 }
                Text { anchors.centerIn: parent; visible: d.art === "" || !d.playing; text: d.playing ? "󰝚" : "󰐊"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(14)); color: ThemeBackend.text }
                RotationAnimation on rotation { from: 0; to: 360; duration: 14000; loops: Animation.Infinite; running: d.playing && d.art !== "" }
            }
            Text {
                id: mediaTxt
                visible: !look.v
                anchors.left: artBox.right; anchors.leftMargin: look.pad; anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, Math.round(Scaler.s(180)))
                elide: Text.ElideRight
                text: d.track
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(12)); font.weight: Font.Bold
                color: ThemeBackend.text
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: m => { if (m.button === Qt.LeftButton) d.playPause(); else d.open("music"); }
            }
        }
    }

    // middle: the clock
    Island {
        id: clockIsland
        visible: !look.serp
        k: look.rise(2)
        width: look.v ? look.across : clockG.implicitWidth + look.pad * 3
        height: look.v ? clockG.implicitHeight + look.pad * 3 : look.across
        x: look.v ? look.m : (look.width - width) / 2
        y: look.v ? (look.height - height) / 2 : look.m
        radius: look.v ? look.across / 2 : look.across / 2
        Grid {
            id: clockG
            anchors.centerIn: parent
            columns: look.v ? 1 : 100
            spacing: look.v ? 0 : Math.round(Scaler.s(6))
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            Text { text: look.v ? d.hh : d.hh + ":" + d.mm; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(15)); font.weight: Font.Black; color: ThemeBackend.text }
            Text { visible: look.v; text: d.mm; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(15)); font.weight: Font.Black; color: ThemeBackend.mauve }
            Rectangle { visible: look.v; width: look.across * 0.36; height: 1; color: Qt.alpha(ThemeBackend.mauve, 0.35) }
            Text { text: look.v ? d.dayShort.toUpperCase() : d.dayShort + " " + d.dateShort; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(look.v ? 9 : 11)); font.weight: Font.Bold; color: ThemeBackend.subtext0 }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: d.open("calendar") }
    }

    // end: tray + status
    Grid {
        id: endG
        visible: !look.serp
        columns: look.v ? 1 : 100
        spacing: look.gap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        x: look.v ? look.m : look.width - width - look.m
        y: look.v ? look.height - height - look.m : look.m
        Island {
            k: look.rise(3)
            visible: d.trayItems.length > 0
            width: look.v ? look.across : tray.implicitWidth + look.pad * 2
            height: look.v ? tray.implicitHeight + look.pad * 2 : look.across
            TrayStrip { id: tray; anchors.centerIn: parent; d: d; cell: look.cell }
        }
        Island {
            k: look.rise(4)
            width: look.v ? look.across : stat.implicitWidth + look.pad * 2
            height: look.v ? stat.implicitHeight + look.pad * 2 : look.across
            Grid {
                id: stat
                anchors.centerIn: parent
                columns: look.v ? 1 : 100
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter
                Glyph { size: look.cell; text: d.kb; visible: d.kb !== ""; onPressed: d.nextKb() }
                Glyph { size: look.cell; icon: d.netIcon; tint: d.netUp ? ThemeBackend.text : ThemeBackend.overlay1; onPressed: d.open("network", "wifi") }
                Glyph { size: look.cell; icon: d.btIcon; tint: d.btCount > 0 ? ThemeBackend.mauve : ThemeBackend.text; onPressed: d.open("network", "bt") }
                Glyph {
                    size: look.cell; icon: d.volIcon; tint: d.muted ? ThemeBackend.overlay1 : ThemeBackend.text
                    onPressed: b => b === Qt.LeftButton ? d.open("volume") : d.toggleMute()
                    onWheel: dy => d.nudgeVolume(dy > 0 ? 5 : -5)
                }
                Glyph { size: look.cell; icon: d.batIcon; visible: d.hasBattery; tint: d.battery < 15 && !d.charging ? ThemeBackend.red : ThemeBackend.text; onPressed: d.open("system") }
                Glyph { size: look.cell; icon: "󰐥"; visible: !d.hasBattery; tint: ThemeBackend.red; hoverTint: ThemeBackend.red; hoverFill: Qt.alpha(ThemeBackend.red, 0.16); onPressed: d.open("system") }
            }
        }
    }

    FacesLayout { anchors.fill: parent; visible: look.serp; bar: look.bar; chrome: "islands"; margin: look.m; across: look.across; gap: look.gap }
}
