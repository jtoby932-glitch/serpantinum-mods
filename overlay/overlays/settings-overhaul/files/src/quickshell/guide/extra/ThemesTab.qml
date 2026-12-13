import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// desktop themes: Settings > Theme > Desktop themes. One click sets the bar, dock, Super menu, island, launcher
// and lock screen designs plus window gaps, corners, border and motion, through ~/.local/bin/serp-theme
// (which writes them with serp-settings setmany). Themes of your own live in ~/.config/serp-settings/themes.json.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/serp-theme"
    readonly property bool side: SurfaceRegistry.isSideBar
    property var st: ({ presets: [], custom: [], current: "", undo: false, last: null })
    property string busy: ""

    function refresh() { listProc.running = true; }
    function run(args, label) {
        tab.busy = label || "";
        runProc.command = [tab.tool].concat(args);
        runProc.running = true;
    }
    Process {
        id: listProc
        command: [tab.tool, "list"]
        stdout: StdioCollector { onStreamFinished: { try { tab.st = JSON.parse(text); } catch (e) {} } }
    }
    Process {
        id: runProc
        onExited: { tab.busy = ""; tab.refresh(); }
    }
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: tab.visible; onTriggered: tab.refresh() }

    readonly property var names: ({
        capsule: "Capsule", line: "Line", classic: "Classic", islands: "Islands", rail: "Rail", glass: "Glass", ribbon: "Ribbon", neon: "Neon",
        shelf: "Shelf", bubbles: "Bubbles", minimal: "Minimal", tiles: "Tiles",
        grid: "Grid", ring: "Ring", strip: "Strip", sidebar: "Sidebar", deck: "Deck", bento: "Bento",
        off: "Off", pill: "Pill", notch: "Notch", orb: "Orb", halo: "Halo", split: "Split",
        prism: "Prism", orbit: "Orbit", carousel: "Carousel", signal: "Signal"
    })
    // the wallpaper you have now, so every preview shows your own desktop (videos keep the plain backdrop)
    readonly property string wallpaper: {
        let es = (typeof Wallpaper !== "undefined" && Wallpaper.engines) ? Wallpaper.engines : {};
        for (let k in es) {
            let p = es[k] && es[k].currentWallpaperPath ? String(es[k].currentWallpaperPath) : "";
            if (p !== "" && /\.(png|jpe?g|webp|bmp|gif)$/i.test(p)) return p;
        }
        return "";
    }
    readonly property var layoutNames: ({ "listening": "Listening", "planner": "Planner", "centre_clock": "Centre clock", "big_clock": "Big clock", "corners": "Corners", "wellbeing": "Wellbeing" })
    function nm(v) { return tab.layoutNames[v] || tab.names[v] || (v ? String(v).charAt(0).toUpperCase() + String(v).slice(1) : "?"); }

    // a little desktop drawn from a theme's values: the bar, two windows, the island and the dock
    component Sketch: Item {
        id: sk
        property var v: ({})
        property bool live: false
        property real t: 0
        anchors.fill: parent
        readonly property string bar: v["look.bar_style"] || "classic"
        readonly property string dock: v["look.dock_style"] || "classic"
        readonly property string isl: v["look.island_style"] || "off"
        readonly property real th: Math.round(height * 0.085)
        readonly property real gout: Math.max(2, (v["general.gaps_out"] || 6) * 0.55)
        readonly property real gin: Math.max(1, (v["general.gaps_in"] || 4) * 0.55)
        readonly property real rr: (v["decoration.rounding"] || 0) * 0.4
        readonly property real bw: Math.max(1, (v["general.border_size"] || 1))
        readonly property bool dim: v["decoration.dim_inactive"] === true
        readonly property real dockH: height * 0.13
        // the work area
        readonly property real ax: (tab.side ? th + (bar === "glass" || bar === "islands" ? 3 : 0) : 0) + gout
        readonly property real ay: (tab.side ? 0 : th) + gout + (isl === "notch" || isl === "pill" || isl === "halo" || isl === "split" || isl === "orb" ? height * 0.07 : 0)
        readonly property real aw: width - ax - gout
        readonly property real ah: height - ay - gout - dockH - 4

        // windows
        Rectangle {
            x: sk.ax; y: sk.ay; width: sk.aw * 0.58 - sk.gin / 2; height: sk.ah
            radius: sk.rr; color: Qt.alpha(ThemeBackend.base, 0.74)
            border.width: sk.bw; border.color: ThemeBackend.mauve
            Rectangle { x: 6; y: 6; width: parent.width * 0.4; height: 3; radius: 1.5; color: Qt.alpha(ThemeBackend.text, 0.35) }
            Rectangle { x: 6; y: 13; width: parent.width * 0.6; height: 3; radius: 1.5; color: Qt.alpha(ThemeBackend.text, 0.2) }
        }
        Rectangle {
            x: sk.ax + sk.aw * 0.58 + sk.gin / 2; y: sk.ay; width: sk.aw * 0.42 - sk.gin / 2; height: sk.ah
            radius: sk.rr; color: Qt.alpha(ThemeBackend.base, sk.dim ? 0.4 : 0.62)
            border.width: sk.bw; border.color: Qt.alpha(ThemeBackend.text, 0.12)
            Rectangle { x: 6; y: 6; width: parent.width * 0.5; height: 3; radius: 1.5; color: Qt.alpha(ThemeBackend.text, sk.dim ? 0.12 : 0.3) }
        }

        // the bar
        Item {
            id: barBox
            width: tab.side ? sk.th : sk.width
            height: tab.side ? sk.height : sk.th
            Rectangle {   // classic / neon / ribbon / rail: a strip along the edge
                visible: sk.bar === "classic" || sk.bar === "neon" || sk.bar === "ribbon"
                anchors.fill: parent
                color: sk.bar === "neon" ? ThemeBackend.crust : Qt.alpha(ThemeBackend.base, 0.95)
                gradient: sk.bar === "ribbon" ? ribbonG : null
                Gradient { id: ribbonG; orientation: tab.side ? Gradient.Vertical : Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.lighter(ThemeBackend.mauve, 1.08) } GradientStop { position: 1; color: Qt.darker(ThemeBackend.mauve, 1.18) } }
            }
            Rectangle {
                visible: sk.bar === "neon"
                width: tab.side ? 1.5 : parent.width; height: tab.side ? parent.height : 1.5
                x: tab.side ? parent.width - width : 0; y: tab.side ? 0 : parent.height - height
                color: ThemeBackend.mauve
            }
            Rectangle {
                visible: sk.bar === "rail"
                anchors.fill: parent
                gradient: Gradient { orientation: tab.side ? Gradient.Horizontal : Gradient.Vertical
                    GradientStop { position: 0; color: Qt.alpha(ThemeBackend.crust, 0.9) } GradientStop { position: 1; color: "transparent" } }
            }
            Rectangle {   // glass: a floating slab
                visible: sk.bar === "glass"
                x: tab.side ? 2 : sk.width * 0.06; y: tab.side ? sk.height * 0.04 : 2
                width: tab.side ? parent.width - 2 : sk.width * 0.88; height: tab.side ? sk.height * 0.92 : parent.height - 2
                radius: Math.min(width, height) / 2.5
                color: Qt.tint(ThemeBackend.base, Qt.alpha(ThemeBackend.mauve, 0.18)); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.5)
            }
            Repeater {    // islands: three floating chunks
                model: sk.bar === "islands" ? 3 : 0
                delegate: Rectangle {
                    required property int index
                    readonly property real along: index === 1 ? 0.14 : 0.22
                    readonly property real pos: index === 0 ? 0.03 : index === 1 ? 0.43 : 0.75
                    x: tab.side ? 2 : sk.width * pos; y: tab.side ? sk.height * pos : 2
                    width: tab.side ? barBox.width - 2 : sk.width * along; height: tab.side ? sk.height * along : barBox.height - 2
                    radius: Math.min(width, height) / 2; color: Qt.alpha(ThemeBackend.base, 0.95)
                }
            }
            // workspaces
            Repeater {
                model: 5
                delegate: Rectangle {
                    required property int index
                    readonly property bool on: index === (sk.live ? Math.floor(sk.t / (Math.PI * 2) * 5) % 5 : 1)
                    readonly property real p: (sk.bar === "glass" ? 0.1 : 0.08) + index * 0.035
                    width: sk.bar === "neon" ? 3.5 : (on && !tab.side ? 6 : 3); height: sk.bar === "neon" ? 3.5 : (on && tab.side ? 6 : 3)
                    radius: sk.bar === "neon" ? 0 : 1.5; rotation: sk.bar === "neon" ? 45 : 0
                    x: tab.side ? (barBox.width - width) / 2 + (sk.bar === "glass" || sk.bar === "islands" ? 1 : 0) : sk.width * p
                    y: tab.side ? sk.height * p : (barBox.height - height) / 2
                    color: sk.bar === "ribbon" ? (on ? ThemeBackend.crust : Qt.alpha(ThemeBackend.crust, 0.5))
                         : on ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.text, 0.45)
                }
            }
        }

        // the island
        Rectangle {
            visible: sk.isl !== "off"
            readonly property bool orb: sk.isl === "orb"
            width: orb ? sk.height * 0.07 : sk.width * (sk.isl === "split" ? 0.13 : 0.17)
            height: orb ? width : sk.height * (sk.isl === "notch" ? 0.065 : 0.055)
            x: (sk.width - width) / 2 + (tab.side ? sk.th / 2 : 0) - (sk.isl === "split" ? sk.height * 0.03 : 0)
            y: sk.isl === "notch" ? (tab.side ? 0 : sk.th) : (tab.side ? 3 : sk.th + 3)
            radius: height / 2
            topLeftRadius: sk.isl === "notch" ? 0 : height / 2; topRightRadius: sk.isl === "notch" ? 0 : height / 2
            color: ThemeBackend.crust
            border.width: sk.isl === "halo" ? 1.5 : 0
            border.color: ThemeBackend.mauve
            Rectangle { anchors.verticalCenter: parent.verticalCenter; x: parent.height * 0.35; width: parent.height * 0.35; height: width; radius: width / 2; color: ThemeBackend.mauve; visible: !parent.orb }
            Rectangle { visible: parent.orb; anchors.centerIn: parent; width: parent.width * 0.4; height: width; radius: width / 2; color: ThemeBackend.mauve }
            Rectangle {
                visible: sk.isl === "split"
                x: parent.width + 2; y: 0; width: parent.height; height: parent.height; radius: height / 2
                color: ThemeBackend.crust; border.width: 1.5; border.color: ThemeBackend.mauve
            }
        }

        // the dock
        Item {
            id: dockBox
            visible: !sk.v["theme.no_dock"]          // a bare theme hides the dock
            readonly property real sz: sk.dockH * 0.62
            readonly property real gap: sz * 0.3
            readonly property real rowW: 5 * sz + 4 * gap
            width: rowW; height: sz
            x: (sk.width - rowW) / 2 + (tab.side ? sk.th / 2 : 0)
            y: sk.height - sz - sk.dockH * 0.24
            Rectangle {   // classic and neon: the panel
                visible: sk.dock === "classic" || sk.dock === "neon"
                x: -dockBox.gap; y: -dockBox.gap * 0.7; width: dockBox.rowW + dockBox.gap * 2; height: dockBox.sz + dockBox.gap * 1.4
                radius: dockBox.gap * 1.2
                color: sk.dock === "neon" ? ThemeBackend.crust : Qt.alpha(ThemeBackend.base, 0.95)
                border.width: sk.dock === "neon" ? 1.5 : 0; border.color: ThemeBackend.mauve
            }
            Rectangle {   // shelf
                visible: sk.dock === "shelf"
                x: -dockBox.gap; y: dockBox.sz * 0.5; width: dockBox.rowW + dockBox.gap * 2; height: dockBox.sz * 0.6
                radius: dockBox.gap * 0.8
                color: Qt.tint(ThemeBackend.base, Qt.alpha(ThemeBackend.mauve, 0.25)); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.4)
            }
            Repeater {
                model: 5
                delegate: Item {
                    required property int index
                    x: index * (dockBox.sz + dockBox.gap); width: dockBox.sz; height: dockBox.sz
                    readonly property var tints: [ThemeBackend.blue, ThemeBackend.peach, ThemeBackend.green, ThemeBackend.mauve, ThemeBackend.red]
                    Rectangle {
                        visible: sk.dock === "classic" || sk.dock === "bubbles" || sk.dock === "tiles"
                        anchors.fill: parent
                        radius: sk.dock === "bubbles" ? width / 2 : width * 0.28
                        color: sk.dock === "tiles" ? Qt.tint(ThemeBackend.surface0, Qt.alpha(ThemeBackend.mauve, 0.35)) : ThemeBackend.surface0
                        border.width: (sk.dock === "bubbles" || sk.dock === "tiles") && parent.index < 3 ? 1 : 0
                        border.color: parent.index === 0 ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, 0.5)
                    }
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.56; height: width; radius: width * 0.3; color: parent.tints[parent.index] }
                    Rectangle {
                        visible: parent.index < 3 && sk.dock !== "bubbles"
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: sk.dock === "tiles" ? parent.height - 3 : parent.height + 1.5
                        width: sk.dock === "minimal" || sk.dock === "neon" ? (parent.index === 0 ? parent.width * 0.6 : parent.width * 0.22) : 2.5
                        height: sk.dock === "minimal" || sk.dock === "neon" ? 1.5 : 2.5; radius: 1
                        color: parent.index === 0 || sk.dock === "neon" ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.text, 0.6)
                    }
                }
            }
        }
    }

    // a theme you can click
    component ThemeCard: Rectangle {
        id: tc
        property var theme: ({})
        property bool custom: false
        readonly property bool current: tab.st.current === tc.theme.id
        readonly property bool working: tab.busy === tc.theme.id
        readonly property bool hovered: hov.hovered
        property real t: 0
        NumberAnimation on t { from: 0; to: Math.PI * 2; duration: 5000; loops: Animation.Infinite; running: tc.hovered }
        implicitHeight: col.implicitHeight + tab.rootObj.s(24)
        radius: Math.min(ThemeBackend.borderRadius + tab.rootObj.s(4), tab.rootObj.s(18))
        color: hov.hovered ? Qt.alpha(ThemeBackend.surface1, 0.6) : Qt.alpha(ThemeBackend.surface0, 0.55)
        scale: tap.pressed ? 0.985 : (hov.hovered ? 1.012 : 1)
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: 200 } }
        border.width: tc.current ? Math.max(2, tab.rootObj.s(2)) : 1
        border.color: tc.current ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, hov.hovered ? 0.35 : 0.1)
        Behavior on color { ColorAnimation { duration: 160 } }
        ColumnLayout {
            id: col
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: tab.rootObj.s(12)
            spacing: tab.rootObj.s(8)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(col.width * 9 / 16)   // from the card, not from what the layout hands back: no polish loop
                radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(10))
                clip: true
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(ThemeBackend.mauve, 0.2) }
                    GradientStop { position: 1; color: Qt.alpha(ThemeBackend.crust, 0.9) }
                }
                Image {   // your wallpaper behind the little desktop, drifting slowly while you point at it
                    anchors.fill: parent
                    anchors.margins: -tab.rootObj.s(6)
                    source: tab.wallpaper !== "" ? "file://" + tab.wallpaper : ""
                    sourceSize.width: 520
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    opacity: status === Image.Ready ? 1 : 0
                    scale: tc.hovered ? 1.08 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                    Behavior on scale { NumberAnimation { duration: 2400; easing.type: Easing.OutCubic } }
                }
                Rectangle { anchors.fill: parent; color: Qt.alpha(ThemeBackend.crust, tc.hovered ? 0.18 : 0.32); Behavior on color { ColorAnimation { duration: 200 } } }
                Sketch { v: tc.theme.values || ({}); live: tc.hovered; t: tc.t }
                Rectangle {   // "in use" badge
                    visible: tc.current
                    x: tab.rootObj.s(8); y: tab.rootObj.s(8)
                    implicitWidth: badgeT.implicitWidth + tab.rootObj.s(16); implicitHeight: tab.rootObj.s(20)
                    radius: implicitHeight / 2
                    color: ThemeBackend.mauve
                    scale: tc.current ? 1 : 0.4
                    Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                    Text { id: badgeT; anchors.centerIn: parent; text: "󰄬  In use"; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(10); font.weight: Font.Bold; color: ThemeBackend.crust }
                }
                Rectangle {   // applying: a light that sweeps across
                    anchors.fill: parent; visible: tc.working
                    color: Qt.alpha(ThemeBackend.crust, 0.5)
                    clip: true
                    Rectangle {
                        width: parent.width * 0.4; height: parent.height
                        property real p: -0.4
                        x: p * parent.width
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 0.5; color: Qt.alpha(ThemeBackend.mauve, 0.45) }
                            GradientStop { position: 1; color: "transparent" } }
                        NumberAnimation on p { from: -0.4; to: 1.0; duration: 900; loops: Animation.Infinite; running: tc.working }
                    }
                    Text { anchors.centerIn: parent; text: "Applying…"; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); font.weight: Font.Bold; color: ThemeBackend.text }
                }
                Rectangle {   // a flash when it lands
                    id: flash
                    anchors.fill: parent; radius: parent.radius
                    color: ThemeBackend.mauve; opacity: 0
                    NumberAnimation { id: flashAnim; target: flash; property: "opacity"; from: 0.45; to: 0; duration: 700; easing.type: Easing.OutCubic }
                }
                Connections { target: tc; function onCurrentChanged() { if (tc.current) flashAnim.restart(); } }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: tc.theme.name || ""; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(15); font.weight: Font.Bold; color: tc.current ? ThemeBackend.mauve : ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Text { visible: tc.current; text: "󰄬"; font.family: "Symbols Nerd Font"; font.pixelSize: tab.rootObj.s(14); color: ThemeBackend.mauve }
                Rectangle {   // delete (your own themes only)
                    visible: tc.custom
                    implicitWidth: tab.rootObj.s(26); implicitHeight: implicitWidth; radius: implicitWidth / 2
                    color: delMa.containsMouse ? Qt.alpha(ThemeBackend.red, 0.25) : "transparent"
                    Text { anchors.centerIn: parent; text: "󰆴"; font.family: "Symbols Nerd Font"; font.pixelSize: tab.rootObj.s(13); color: delMa.containsMouse ? ThemeBackend.red : ThemeBackend.subtext0 }
                    MouseArea { id: delMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tab.run(["delete", tc.theme.id], "") }
                }
            }
            Text { Layout.fillWidth: true; text: tc.theme.desc || ""; wrapMode: Text.WordWrap; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); color: ThemeBackend.subtext0 }
            Flow {
                Layout.fillWidth: true
                spacing: tab.rootObj.s(4)
                Repeater {
                    model: {
                        const v = tc.theme.values || {};
                        let l = [["Bar", v["look.bar_style"]], ["Dock", v["look.dock_style"]], ["Menu", v["look.hub_style"]],
                                ["Island", v["look.island_style"]], ["Launcher", v["look.launcher_style"]], ["Lock", v["look.lock_style"]], ["OSD", v["look.osd_style"]]];
                        // premade desktops bring a widget layout the first time (when "Each theme keeps its own widgets" is on)
                        if (tc.theme.widgets) l.unshift(["Widgets", tc.theme.widgets]);
                        return l;
                    }
                    delegate: Rectangle {
                        required property var modelData
                        implicitWidth: chip.implicitWidth + tab.rootObj.s(12); implicitHeight: tab.rootObj.s(20)
                        radius: implicitHeight / 2
                        color: Qt.alpha(ThemeBackend.mauve, 0.1)
                        Text {
                            id: chip; anchors.centerIn: parent
                            text: parent.modelData[0] + " · " + tab.nm(parent.modelData[1])
                            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(10)
                            color: ThemeBackend.subtext1
                        }
                    }
                }
            }
        }
        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: tap; onTapped: if (!tc.current && tab.busy === "") tab.run(["apply", tc.theme.id], tc.theme.id) }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰸌"
            title: "Desktop themes"
            subtitle: "One click sets the look of everything at once: the bar, dock, Super menu, island, launcher, lock screen and on-screen display, plus how windows sit and move. The colours still come from your wallpaper. You can change any part afterwards on its own page."
        }

        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_theme_undo"
                icon: "󰕌"
                title: "Undo"
                description: tab.st.undo ? "Go back to how things were before the last theme you picked" : "Nothing to undo yet: pick a theme first"
                searchKeywords: "desktop theme undo back revert"
                XActionButton { rootObj: tab.rootObj; label: "Undo"; opacity: tab.st.undo ? 1 : 0.4; enabled: tab.st.undo && tab.busy === ""; onClicked: tab.run(["undo"], "undo") }
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_theme_save"
                icon: "󰆓"
                title: "Save what you have now"
                description: "Keeps your current mix of designs, gaps, corners and motion as a theme of your own, shown below"
                searchKeywords: "desktop theme save custom own"
                RowLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: tab.rootObj.s(8)
                    Rectangle {
                        implicitWidth: tab.rootObj.s(200); implicitHeight: tab.rootObj.s(34)
                        radius: implicitHeight / 2
                        color: Qt.alpha(ThemeBackend.surface1, 0.55)
                        border.width: nameIn.activeFocus ? 1 : 0; border.color: ThemeBackend.mauve
                        TextInput {
                            id: nameIn
                            anchors.fill: parent
                            anchors.leftMargin: tab.rootObj.s(14); anchors.rightMargin: tab.rootObj.s(14)
                            verticalAlignment: TextInput.AlignVCenter
                            maximumLength: 40
                            clip: true
                            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12)
                            color: ThemeBackend.text
                            selectionColor: Qt.alpha(ThemeBackend.mauve, 0.4)
                            onAccepted: saveBtn.clicked()
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: nameIn.text === "" && !nameIn.activeFocus
                                text: "Name it…"
                                font: nameIn.font
                                color: ThemeBackend.overlay1
                            }
                        }
                    }
                    XActionButton {
                        id: saveBtn
                        rootObj: tab.rootObj; label: "Save"
                        opacity: nameIn.text.trim() !== "" ? 1 : 0.4
                        onClicked: if (nameIn.text.trim() !== "") { tab.run(["save", nameIn.text.trim()], ""); nameIn.text = ""; nameIn.focus = false; }
                    }
                }
            }
        }

        SettingsBlob {
            XToggleRow {
                rootObj: tab.rootObj; be: be; key: "look.theme_widgets"; fallback: true
                icon: "󰕰"; title: "Each theme keeps its own widgets"
                description: "Your desktop widgets and the dock are remembered per theme: leave a theme and come back, and its layout comes back with it. Off: themes leave your widgets alone"
                searchKeywords: "desktop theme widgets layout remember dock"
            }
        }

        XSection { rootObj: tab.rootObj; text: "Themes" }
        // A plain Grid, not a GridLayout: the cards take their width from the grid, and a GridLayout feeding that
        // back into the page's ColumnLayout is a polish loop that Qt breaks by leaving later grids unlaid.
        Grid {
            id: presetGrid
            Layout.fillWidth: true
            columns: SerpLook.lookCols   // look.settings_cards
            spacing: tab.rootObj.s(8)
            Repeater {
                model: (tab.st.presets || []).filter(t => !t.widgets)
                delegate: ThemeCard {
                    required property var modelData
                    width: Math.max(0, Math.floor((presetGrid.width - presetGrid.spacing * (presetGrid.columns - 1)) / presetGrid.columns))
                    theme: modelData
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Desktops" }
        Text {
            Layout.fillWidth: true
            text: "Themes that also lay out widgets for you, the first time you pick them. After that each keeps the layout you leave it with. Your own widgets come back when you switch to a theme you used before, or with Undo"
            wrapMode: Text.WordWrap
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); color: ThemeBackend.subtext0
        }
        Grid {
            id: deskGrid
            Layout.fillWidth: true
            columns: SerpLook.lookCols   // look.settings_cards
            spacing: tab.rootObj.s(8)
            Repeater {
                model: (tab.st.presets || []).filter(t => !!t.widgets)
                delegate: ThemeCard {
                    required property var modelData
                    width: Math.max(0, Math.floor((deskGrid.width - deskGrid.spacing * (deskGrid.columns - 1)) / deskGrid.columns))
                    theme: modelData
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Your own"; visible: tab.st.custom.length > 0 }
        Grid {
            id: customGrid
            visible: tab.st.custom.length > 0
            Layout.fillWidth: true
            columns: SerpLook.lookCols
            spacing: tab.rootObj.s(8)
            Repeater {
                model: tab.st.custom
                delegate: ThemeCard {
                    required property var modelData
                    width: Math.max(0, Math.floor((customGrid.width - customGrid.spacing * (customGrid.columns - 1)) / customGrid.columns))
                    theme: modelData
                    custom: true
                }
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: tab.rootObj.s(6)
            Layout.leftMargin: tab.rootObj.s(6); Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            lineHeight: 1.3
            text: "A theme only changes designs and layout, never your wallpaper, apps, keybinds or what's in the menus. The bar's edge and size, the dock's position and anything under Modules stay as you set them. The lock screen design shows next time you lock."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: ThemeBackend.subtext0
        }
    }
}
