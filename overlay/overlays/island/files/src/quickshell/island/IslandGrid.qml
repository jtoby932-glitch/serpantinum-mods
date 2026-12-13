import QtQuick
import Quickshell
import Quickshell.Widgets
import "../"
import "../reusables/behavior"

// island dashboard (IslandGrid): what the island opens into when you rest the pointer on it (look.island_dash). A grid of tiles,
// in the spirit of Caelestia's top dashboard, that you lay out yourself in Settings > Island > Dashboard:
//   look.island_dash_layout  "media:large,calendar:large,clock:small,…" (order = place, size = small|wide|tall|large,
//                            a third ":off" part hides a tile)
//   look.island_dash_cols    how many cells across (3-6)
//   look.island_dash_cell    compact | normal | large, how big one cell is
// Tiles are packed in order into the first free spot that fits, row by row, like a dense CSS grid.
Item {
    id: d
    property string layout: "media:large,calendar:large,clock:small,weather:small,stats:small,user:small"
    property int cols: 4
    property string cellSize: "normal"
    property bool open: false                 // only does work (stats, uptime, clock) while it is open
    function s(v) { return Math.round(Scaler.s(v)); }

    readonly property real cell: d.s(d.cellSize === "compact" ? 98 : d.cellSize === "large" ? 140 : 118)
    readonly property real gap: d.s(10)
    readonly property real k: d.cell / d.s(118)           // text and icons scale with the cell
    function f(v) { return Math.max(8, Math.round(Scaler.s(v) * d.k)); }

    readonly property var known: ["user", "weather", "clock", "calendar", "media", "stats"]
    readonly property var spans: ({ small: [1, 1], wide: [2, 1], tall: [1, 2], large: [2, 2] })

    // [{ id, size, c, r, w, h }] packed into the grid
    readonly property var placed: {
        let out = [], occ = [], seen = {};
        let C = Math.max(1, d.cols);
        let free = (r, c, w, h) => {
            if (c + w > C) return false;
            for (let y = r; y < r + h; y++) for (let x = c; x < c + w; x++) if (occ[y] && occ[y][x]) return false;
            return true;
        };
        for (const part of String(d.layout).split(",")) {
            let bits = part.trim().split(":"), id = bits[0], size = bits[1];
            if (d.known.indexOf(id) < 0 || seen[id] || bits[2] === "off") continue;   // ":off" = hidden, keeps its size
            seen[id] = true;
            let sp = d.spans[size] || d.spans.small;
            let w = Math.min(sp[0], C), h = sp[1];
            let done = false;
            for (let r = 0; !done && r < 64; r++) for (let c = 0; !done && c < C; c++) {
                if (!free(r, c, w, h)) continue;
                for (let y = r; y < r + h; y++) { occ[y] = occ[y] || []; for (let x = c; x < c + w; x++) occ[y][x] = true; }
                out.push({ id: id, size: size || "small", c: c, r: r, w: w, h: h });
                done = true;
            }
        }
        return out;
    }
    readonly property int usedCols: { let m = 0; for (const t of d.placed) m = Math.max(m, t.c + t.w); return m; }
    readonly property int usedRows: { let m = 0; for (const t of d.placed) m = Math.max(m, t.r + t.h); return m; }
    readonly property real wantW: d.usedCols > 0 ? d.usedCols * d.cell + (d.usedCols - 1) * d.gap : 0
    readonly property real wantH: d.usedRows > 0 ? d.usedRows * d.cell + (d.usedRows - 1) * d.gap : 0
    readonly property bool has: d.placed.length > 0
    function shows(id) { for (const t of d.placed) if (t.id === id) return true; return false; }
    implicitWidth: d.wantW
    implicitHeight: d.wantH

    property date now: new Date()
    Timer { interval: 1000; running: d.open; repeat: true; triggeredOnStart: true; onTriggered: d.now = new Date() }
    // the first sample takes a moment after opening; show a dash, not "0%", until it lands (RAM is never really 0)
    readonly property bool statsReady: SysData.ramPercent > 0

    // the live numbers are only asked for while the dashboard is open
    SubscriptionGate { target: SysData; wanted: d.open && d.shows("stats") }
    property bool upReg: false
    readonly property bool wantUp: d.open && d.shows("user")
    onWantUpChanged: {
        if (d.wantUp && !d.upReg) { SystemInfo.registerUptime(); d.upReg = true; }
        else if (!d.wantUp && d.upReg) { SystemInfo.unregisterUptime(); d.upReg = false; }
    }
    Component.onDestruction: if (d.upReg) SystemInfo.unregisterUptime()

    readonly property string mono: "JetBrainsMono Nerd Font"

    component Tile: Rectangle {
        property int cw: 1
        property int ch: 1
        readonly property bool wide: cw >= 2
        readonly property bool tall: ch >= 2
        radius: d.s(18)
        color: Qt.alpha(ThemeBackend.surface0, 0.5)
        border.width: 1
        border.color: Qt.alpha(ThemeBackend.text, 0.05)
    }
    component VBar: Item {
        id: vb
        property real v: 0
        property string glyph: ""
        property string label: ""
        width: d.f(30); height: parent ? parent.height : 0
        Text { id: vbVal; anchors.horizontalCenter: parent.horizontalCenter; text: vb.label; font.family: d.mono; font.pixelSize: d.f(10); font.weight: Font.Bold; color: ThemeBackend.text }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: vbVal.height + d.s(5); width: d.f(9); height: Math.max(0, parent.height - y - vbIcon.height - d.s(6))
            radius: width / 2; color: Qt.alpha(ThemeBackend.text, 0.08)
            Rectangle {
                anchors.bottom: parent.bottom; width: parent.width; radius: width / 2
                height: Math.max(width, parent.height * Math.max(0, Math.min(1, vb.v)))
                color: ThemeBackend.mauve
                Behavior on height { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
            }
        }
        Text { id: vbIcon; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; text: vb.glyph; font.family: d.mono; font.pixelSize: d.f(14); color: ThemeBackend.subtext0 }
    }
    component HBar: Item {
        id: hb
        property real v: 0
        property string glyph: ""
        property string label: ""
        height: d.f(22); width: parent ? parent.width : 0
        Text { id: hbIcon; anchors.verticalCenter: parent.verticalCenter; text: hb.glyph; font.family: d.mono; font.pixelSize: d.f(14); color: ThemeBackend.subtext0; width: d.f(20) }
        Text { id: hbVal; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: hb.label; font.family: d.mono; font.pixelSize: d.f(10); font.weight: Font.Bold; color: ThemeBackend.text; width: d.f(32); horizontalAlignment: Text.AlignRight }
        Rectangle {
            x: hbIcon.width + d.s(6); anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - x - hbVal.width - d.s(6)); height: d.f(8); radius: height / 2
            color: Qt.alpha(ThemeBackend.text, 0.08)
            Rectangle {
                height: parent.height; radius: height / 2; color: ThemeBackend.mauve
                width: Math.max(height, parent.width * Math.max(0, Math.min(1, hb.v)))
                Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
            }
        }
    }
    component Ctl: Item {
        id: cb
        property string glyph: ""
        property bool big: false
        signal clicked()
        width: d.f(big ? 40 : 30); height: width
        Rectangle { anchors.fill: parent; radius: width / 2; color: cb.big ? ThemeBackend.mauve : (cm.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.18) : "transparent") }
        Text { anchors.centerIn: parent; text: cb.glyph; font.family: d.mono; font.pixelSize: d.f(cb.big ? 18 : 15); color: cb.big ? ThemeBackend.crust : (cm.containsMouse ? ThemeBackend.mauve : ThemeBackend.text) }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cb.clicked() }
    }


    Repeater {
        model: d.placed
        delegate: Loader {
            required property var modelData
            x: modelData.c * (d.cell + d.gap) + (d.width - d.wantW) / 2
            y: modelData.r * (d.cell + d.gap)
            width: modelData.w * d.cell + (modelData.w - 1) * d.gap
            height: modelData.h * d.cell + (modelData.h - 1) * d.gap
            sourceComponent: modelData.id === "user" ? userT : modelData.id === "weather" ? weatherT : modelData.id === "clock" ? clockT
                           : modelData.id === "calendar" ? calT : modelData.id === "media" ? mediaT : statsT
            onLoaded: { item.cw = modelData.w; item.ch = modelData.h; }
        }
    }

    // ── you: picture, name and how long the machine has been up ──
    Component {
        id: userT
        Tile {
            id: ut
            // wide: picture beside the text
            Row {
                visible: ut.wide && !ut.tall
                anchors.centerIn: parent
                spacing: d.s(12)
                IslandDashAvatar { sz: Math.min(ut.height - d.s(36), d.f(72)); anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: d.s(3)
                    Text { text: SystemInfo.username; font.family: d.mono; font.pixelSize: d.f(14); font.weight: Font.Bold; color: ThemeBackend.text }
                    Text { text: SystemInfo.hostname || ""; visible: text !== ""; font.family: d.mono; font.pixelSize: d.f(10); color: ThemeBackend.overlay1 }
                    Text { text: "󰔟 " + (SystemInfo.uptime || "…"); font.family: d.mono; font.pixelSize: d.f(10); color: ThemeBackend.subtext0 }
                }
            }
            // small, tall, large: stacked
            Column {
                visible: !(ut.wide && !ut.tall)
                anchors.centerIn: parent
                spacing: d.s(ut.tall ? 10 : 5)
                IslandDashAvatar { anchors.horizontalCenter: parent.horizontalCenter; sz: ut.tall ? Math.min(ut.width * 0.6, d.f(110)) : Math.min(ut.height * 0.46, d.f(56)) }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: SystemInfo.username; font.family: d.mono; font.pixelSize: d.f(ut.tall ? 15 : 12); font.weight: Font.Bold; color: ThemeBackend.text }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, ut.width - d.s(16)); elide: Text.ElideRight
                    text: "󰔟 " + (SystemInfo.uptime || "…"); font.family: d.mono; font.pixelSize: d.f(9); color: ThemeBackend.subtext0
                }
                Text { visible: ut.tall && text !== ""; anchors.horizontalCenter: parent.horizontalCenter; text: SystemInfo.hostname || ""; font.family: d.mono; font.pixelSize: d.f(10); color: ThemeBackend.overlay1 }
            }
        }
    }

    // ── weather: the icon, the temperature, what it's doing ──
    Component {
        id: weatherT
        Tile {
            id: wt
            readonly property bool ok: Weather.currentTempFormatted !== "" && Weather.currentTempFormatted !== "--°"
            readonly property string desc: Weather.data && Weather.data.desc ? Weather.data.desc : (wt.ok ? "" : "No weather yet")
            readonly property bool big: wt.wide && wt.tall
            Row {
                visible: wt.wide && !wt.tall
                anchors.centerIn: parent
                spacing: d.s(14)
                Text { anchors.verticalCenter: parent.verticalCenter; text: Weather.currentIcon || "󰖐"; font.family: "Symbols Nerd Font"; font.pixelSize: d.f(52); color: Weather.currentHex || ThemeBackend.yellow }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: wt.ok ? Weather.currentTempFormatted : "--°"; font.family: d.mono; font.pixelSize: d.f(28); font.weight: Font.Black; color: ThemeBackend.text }
                    Text { text: wt.desc; width: Math.min(implicitWidth, wt.width * 0.5); elide: Text.ElideRight; font.family: d.mono; font.pixelSize: d.f(10); color: ThemeBackend.subtext0 }
                }
            }
            Column {
                visible: !(wt.wide && !wt.tall)
                anchors.centerIn: parent
                spacing: d.s(wt.tall ? 8 : 2)
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.currentIcon || "󰖐"; font.family: "Symbols Nerd Font"; font.pixelSize: d.f(wt.big ? 84 : wt.tall ? 60 : 38); color: Weather.currentHex || ThemeBackend.yellow }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: wt.ok ? Weather.currentTempFormatted : "--°"; font.family: d.mono; font.pixelSize: d.f(wt.big ? 36 : wt.tall ? 28 : 20); font.weight: Font.Black; color: ThemeBackend.text }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: wt.width - d.s(16); horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    visible: text !== ""; text: wt.desc
                    font.family: d.mono; font.pixelSize: d.f(wt.tall ? 11 : 9); color: ThemeBackend.subtext0
                }
            }
        }
    }

    // ── clock ──
    Component {
        id: clockT
        Tile {
            id: kt
            // wide: hh:mm on one line with the date under it
            Column {
                visible: kt.wide && !kt.tall
                anchors.centerIn: parent
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    Text { text: Qt.formatDateTime(d.now, "hh"); font.family: d.mono; font.pixelSize: d.f(46); font.weight: Font.Black; color: ThemeBackend.mauve }
                    Text { text: ":" + Qt.formatDateTime(d.now, "mm"); font.family: d.mono; font.pixelSize: d.f(46); font.weight: Font.Black; color: ThemeBackend.text }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(d.now, "dddd d MMMM"); font.family: d.mono; font.pixelSize: d.f(11); font.weight: Font.Bold; color: ThemeBackend.subtext0 }
            }
            // small, tall, large: hours over minutes
            Column {
                id: stack
                visible: !(kt.wide && !kt.tall)
                anchors.centerIn: parent
                spacing: -d.s(4)
                readonly property real big: d.f(kt.wide && kt.tall ? 88 : kt.tall ? 58 : 36)
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(d.now, "hh"); font.family: d.mono; font.pixelSize: stack.big; font.weight: Font.Black; color: ThemeBackend.mauve }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(d.now, "mm"); font.family: d.mono; font.pixelSize: stack.big; font.weight: Font.Black; color: ThemeBackend.text }
                Text { anchors.horizontalCenter: parent.horizontalCenter; topPadding: d.s(6); text: Qt.formatDateTime(d.now, kt.tall ? "dddd d" : "ddd d"); font.family: d.mono; font.pixelSize: d.f(kt.tall ? 12 : 10); font.weight: Font.Bold; color: ThemeBackend.subtext0 }
            }
        }
    }

    // ── calendar ──
    Component {
        id: calT
        Tile {
            id: ct
            readonly property int y0: d.now.getFullYear()
            readonly property int m0: d.now.getMonth()
            readonly property int first: (new Date(ct.y0, ct.m0, 1).getDay() + 6) % 7      // Monday first
            readonly property int days: new Date(ct.y0, ct.m0 + 1, 0).getDate()
            readonly property int wd: (d.now.getDay() + 6) % 7
            readonly property real colW: (width - d.s(20)) / 7
            readonly property real rh: (height - d.s(44)) / 7
            // small: the day, big
            Column {
                visible: !ct.wide && !ct.tall
                anchors.centerIn: parent
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(d.now, "ddd").toUpperCase(); font.family: d.mono; font.pixelSize: d.f(11); font.weight: Font.Black; color: ThemeBackend.mauve }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: String(d.now.getDate()); font.family: d.mono; font.pixelSize: d.f(44); font.weight: Font.Black; color: ThemeBackend.text }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(d.now, "MMMM"); font.family: d.mono; font.pixelSize: d.f(10); color: ThemeBackend.subtext0 }
            }
            // wide: this week
            Item {
                visible: ct.wide && !ct.tall
                anchors.fill: parent; anchors.margins: d.s(12)
                Text { text: Qt.formatDateTime(d.now, "MMMM yyyy"); font.family: d.mono; font.pixelSize: d.f(12); font.weight: Font.Bold; color: ThemeBackend.text }
                Row {
                    anchors.bottom: parent.bottom
                    Repeater {
                        model: 7
                        delegate: Item {
                            id: wday
                            required property int index
                            readonly property date day: new Date(d.now.getFullYear(), d.now.getMonth(), d.now.getDate() - ct.wd + index)
                            readonly property bool today: index === ct.wd
                            width: (ct.width - d.s(24)) / 7; height: d.f(58)
                            Rectangle { anchors.fill: parent; anchors.margins: d.s(2); radius: d.s(10); color: wday.today ? ThemeBackend.mauve : "transparent" }
                            Column {
                                anchors.centerIn: parent
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: ["M", "T", "W", "T", "F", "S", "S"][wday.index]; font.family: d.mono; font.pixelSize: d.f(9); font.weight: Font.Bold; color: wday.today ? ThemeBackend.crust : ThemeBackend.overlay1 }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: String(wday.day.getDate()); font.family: d.mono; font.pixelSize: d.f(15); font.weight: Font.Black; color: wday.today ? ThemeBackend.crust : ThemeBackend.text }
                            }
                        }
                    }
                }
            }
            // tall, large: the month
            Item {
                visible: ct.tall
                anchors.fill: parent
                Text { x: d.s(12); y: d.s(10); text: Qt.formatDateTime(d.now, ct.wide ? "MMMM yyyy" : "MMM yyyy"); font.family: d.mono; font.pixelSize: d.f(12); font.weight: Font.Bold; color: ThemeBackend.text }
                Grid {
                    x: d.s(10); y: d.s(32)
                    columns: 7
                    Repeater {
                        model: ["M", "T", "W", "T", "F", "S", "S"]
                        delegate: Text { required property string modelData; width: ct.colW; height: ct.rh; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; font.family: d.mono; font.pixelSize: d.f(9); font.weight: Font.Bold; color: ThemeBackend.overlay1 }
                    }
                    Repeater {
                        model: 42
                        delegate: Item {
                            id: mday
                            required property int index
                            readonly property int day: index - ct.first + 1
                            readonly property bool real: day >= 1 && day <= ct.days
                            readonly property bool today: real && day === d.now.getDate()
                            width: ct.colW; height: ct.rh
                            Rectangle { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.95; height: width; radius: width / 2; color: ThemeBackend.mauve; visible: mday.today }
                            Text {
                                anchors.centerIn: parent
                                text: mday.real ? String(mday.day) : ""
                                font.family: d.mono; font.pixelSize: d.f(ct.wide ? 11 : 9); font.weight: mday.today ? Font.Black : Font.Normal
                                color: mday.today ? ThemeBackend.crust : (mday.index % 7 >= 5 ? ThemeBackend.subtext0 : ThemeBackend.text)
                            }
                        }
                    }
                }
            }
        }
    }

    // ── media ──
    Component {
        id: mediaT
        Tile {
            id: mt
            readonly property var p: MprisController.activePlayer
            readonly property bool on: MprisController.hasActivePlayer
            readonly property real len: mt.p && mt.p.length > 0 ? mt.p.length : 0
            readonly property real pos: MprisController.livePosition
            readonly property string title: mt.on ? (MprisController.trackTitle || "Unknown") : "Nothing playing"
            readonly property string artist: mt.on ? (MprisController.trackArtist || "") : "Start some music"
            Timer { interval: 1000; running: d.open && MprisController.isPlaying; repeat: true; onTriggered: if (mt.p) mt.p.positionChanged() }
            function prev() { if (mt.p && mt.p.canGoPrevious) mt.p.previous(); }
            function toggle() { if (mt.p && mt.p.canTogglePlaying) mt.p.togglePlaying(); }
            function next() { if (mt.p && mt.p.canGoNext) mt.p.next(); }

            // small: the cover with a play button on it
            Item {
                visible: !mt.wide && !mt.tall
                anchors.fill: parent; anchors.margins: d.s(8)
                IslandDashCover { anchors.fill: parent }
                Rectangle {
                    anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: d.s(6)
                    width: d.f(34); height: width; radius: width / 2; color: ThemeBackend.mauve
                    Text { anchors.centerIn: parent; text: MprisController.isPlaying ? "󰏤" : "󰐊"; font.family: d.mono; font.pixelSize: d.f(16); color: ThemeBackend.crust }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mt.toggle() }
                }
            }
            // wide: cover beside the song
            Item {
                visible: mt.wide && !mt.tall
                anchors.fill: parent; anchors.margins: d.s(12)
                IslandDashCover { id: wc; width: parent.height; height: parent.height }
                Column {
                    x: wc.width + d.s(12); anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x
                    spacing: d.s(3)
                    Text { width: parent.width; elide: Text.ElideRight; text: mt.title; font.family: d.mono; font.pixelSize: d.f(13); font.weight: Font.Bold; color: ThemeBackend.text }
                    Text { width: parent.width; elide: Text.ElideRight; text: mt.artist; font.family: d.mono; font.pixelSize: d.f(10); color: ThemeBackend.subtext0 }
                    Item { width: 1; height: d.s(4) }
                    IslandDashProgress { width: parent.width; len: mt.len; pos: mt.pos; k: d.k }
                    Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: d.s(8)
                    Ctl { anchors.verticalCenter: parent.verticalCenter; glyph: "󰒮"; onClicked: mt.prev() }
                    Ctl { anchors.verticalCenter: parent.verticalCenter; big: true; glyph: MprisController.isPlaying ? "󰏤" : "󰐊"; onClicked: mt.toggle() }
                    Ctl { anchors.verticalCenter: parent.verticalCenter; glyph: "󰒭"; onClicked: mt.next() }
                }
                }
            }
            // tall, large: cover on top, the song and controls under it
            Column {
                visible: mt.tall
                anchors.fill: parent; anchors.margins: d.s(14)
                spacing: d.s(6)
                IslandDashCover {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.max(d.s(40), Math.min(parent.width, parent.height - d.f(118))); height: width
                }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: mt.title; font.family: d.mono; font.pixelSize: d.f(13); font.weight: Font.Bold; color: ThemeBackend.text }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: mt.artist; font.family: d.mono; font.pixelSize: d.f(10); color: ThemeBackend.subtext0 }
                IslandDashProgress { width: parent.width; len: mt.len; pos: mt.pos; k: d.k }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: d.s(8)
                    Ctl { anchors.verticalCenter: parent.verticalCenter; glyph: "󰒮"; onClicked: mt.prev() }
                    Ctl { anchors.verticalCenter: parent.verticalCenter; big: true; glyph: MprisController.isPlaying ? "󰏤" : "󰐊"; onClicked: mt.toggle() }
                    Ctl { anchors.verticalCenter: parent.verticalCenter; glyph: "󰒭"; onClicked: mt.next() }
                }
            }
        }
    }

    // ── system: processor, memory and disk ──
    Component {
        id: statsT
        Tile {
            id: st
            // wide: bars across
            Column {
                visible: st.wide && !st.tall
                anchors.fill: parent; anchors.margins: d.s(16)
                spacing: Math.max(0, (height - d.f(22) * 3) / 2)
                HBar { v: SysData.cpu / 100; label: d.statsReady ? SysData.cpu + "%" : "–"; glyph: "󰻠" }
                HBar { v: SysData.ramPercent / 100; label: d.statsReady ? SysData.ramPercent + "%" : "–"; glyph: "󰍛" }
                HBar { v: SysData.diskPercent / 100; label: d.statsReady ? SysData.diskPercent + "%" : "–"; glyph: "󰋊" }
            }
            // small, tall, large: bars up
            Row {
                visible: !(st.wide && !st.tall)
                anchors.fill: parent; anchors.margins: d.s(12)
                spacing: Math.max(0, (width - d.f(30) * 3) / 2)
                VBar { v: SysData.cpu / 100; label: d.statsReady ? SysData.cpu + "%" : "–"; glyph: "󰻠" }
                VBar { v: SysData.ramPercent / 100; label: d.statsReady ? SysData.ramPercent + "%" : "–"; glyph: "󰍛" }
                VBar { v: SysData.diskPercent / 100; label: d.statsReady ? SysData.diskPercent + "%" : "–"; glyph: "󰋊" }
            }
        }
    }
}
