import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"

// island: the dashboard layout editor (Settings > Island > Dashboard). A live sketch of the grid, then one row per tile:
// show it or not, its size and its place (the arrows). Writes look.island_dash_layout, e.g.
// "media:large,calendar:large,clock:small,weather:small,stats:small:off,user:small" (":off" keeps a hidden tile's place
// and size for when you turn it back on). island/IslandDash.qml packs it the same way as the sketch here.
Rectangle {
    id: ed
    property var rootObj
    property var be
    readonly property string key: "look.island_dash_layout"
    readonly property string dflt: "media:large,calendar:large,clock:small,weather:small,stats:small,user:small"
    readonly property int cols: Math.max(3, Math.min(6, Number(ed.be.hv("look.island_dash_cols", 4)) || 4))
    function s(v) { return ed.rootObj ? ed.rootObj.s(v) : v; }

    readonly property var known: ["media", "calendar", "clock", "weather", "stats", "user"]
    readonly property var names: ({ media: "Media", calendar: "Calendar", clock: "Clock", weather: "Weather", stats: "System", user: "You" })
    readonly property var icons: ({ media: "󰝚", calendar: "󰃭", clock: "󰥔", weather: "󰖐", stats: "󰍛", user: "󰀄" })
    readonly property var sizes: ["small", "wide", "tall", "large"]
    readonly property var spans: ({ small: [1, 1], wide: [2, 1], tall: [1, 2], large: [2, 2] })

    function parse(str) {
        let out = [], seen = {};
        for (const part of String(str || "").split(",")) {
            let b = part.trim().split(":");
            if (ed.known.indexOf(b[0]) < 0 || seen[b[0]]) continue;
            seen[b[0]] = true;
            out.push({ id: b[0], size: ed.sizes.indexOf(b[1]) >= 0 ? b[1] : "small", on: b[2] !== "off" });
        }
        for (const id of ed.known) if (!seen[id]) out.push({ id: id, size: "small", on: false });
        return out;
    }
    function save(list) {
        ed.be.set(ed.key, list.map(t => t.id + ":" + t.size + (t.on ? "" : ":off")).join(","));
    }
    readonly property var items: ed.parse(ed.be.hv(ed.key, ed.dflt))
    function change(i, field, value) {
        let l = ed.items.map(t => ({ id: t.id, size: t.size, on: t.on }));
        l[i][field] = value;
        ed.save(l);
    }
    function move(i, by) {
        let j = i + by;
        if (j < 0 || j >= ed.items.length) return;
        let l = ed.items.map(t => ({ id: t.id, size: t.size, on: t.on }));
        let t = l[i]; l[i] = l[j]; l[j] = t;
        ed.save(l);
    }
    // the same packing as the island: first free spot that fits, row by row
    readonly property var placed: {
        let out = [], occ = [], C = ed.cols;
        let free = (r, c, w, h) => {
            if (c + w > C) return false;
            for (let y = r; y < r + h; y++) for (let x = c; x < c + w; x++) if (occ[y] && occ[y][x]) return false;
            return true;
        };
        for (const t of ed.items) {
            if (!t.on) continue;
            let sp = ed.spans[t.size], w = Math.min(sp[0], C), h = sp[1], done = false;
            for (let r = 0; !done && r < 64; r++) for (let c = 0; !done && c < C; c++) {
                if (!free(r, c, w, h)) continue;
                for (let y = r; y < r + h; y++) { occ[y] = occ[y] || []; for (let x = c; x < c + w; x++) occ[y][x] = true; }
                out.push({ id: t.id, c: c, r: r, w: w, h: h }); done = true;
            }
        }
        return out;
    }
    readonly property int rows: { let m = 1; for (const t of ed.placed) m = Math.max(m, t.r + t.h); return m; }

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + ed.s(28)
    radius: Math.min(ThemeBackend.borderRadius + ed.s(4), ed.s(18))
    color: Qt.alpha(ThemeBackend.surface0, 0.55)
    border.width: 1
    border.color: Qt.alpha(ThemeBackend.mauve, 0.1)

    ColumnLayout {
        id: col
        x: ed.s(14); y: ed.s(14)
        width: ed.width - ed.s(28)
        spacing: ed.s(10)

        // ── the sketch ──
        Item {
            id: sketch
            Layout.fillWidth: true
            readonly property real g: ed.s(6)
            readonly property real cell: Math.min((width - g * (ed.cols - 1)) / ed.cols, ed.s(64))
            implicitHeight: ed.rows * cell + (ed.rows - 1) * g
            readonly property real gridW: ed.cols * cell + (ed.cols - 1) * g
            readonly property real ox: (width - gridW) / 2
            // the empty cells, faintly
            Repeater {
                model: ed.cols * ed.rows
                delegate: Rectangle {
                    required property int index
                    x: sketch.ox + (index % ed.cols) * (sketch.cell + sketch.g); y: Math.floor(index / ed.cols) * (sketch.cell + sketch.g)
                    width: sketch.cell; height: sketch.cell; radius: ed.s(8)
                    color: "transparent"; border.width: 1; border.color: Qt.alpha(ThemeBackend.text, 0.08)
                }
            }
            Repeater {
                model: ed.placed
                delegate: Rectangle {
                    required property var modelData
                    x: sketch.ox + modelData.c * (sketch.cell + sketch.g); y: modelData.r * (sketch.cell + sketch.g)
                    width: modelData.w * sketch.cell + (modelData.w - 1) * sketch.g
                    height: modelData.h * sketch.cell + (modelData.h - 1) * sketch.g
                    radius: ed.s(10)
                    color: Qt.alpha(ThemeBackend.mauve, 0.22); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.6)
                    Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Column {
                        anchors.centerIn: parent
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: ed.icons[modelData.id]; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: ed.s(16); color: ThemeBackend.mauve }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: ed.names[modelData.id]; font.family: ThemeBackend.fontFamily; font.pixelSize: ed.s(10); font.weight: Font.Bold; color: ThemeBackend.text }
                    }
                }
            }
            Text {
                visible: ed.placed.length === 0
                anchors.centerIn: parent
                text: "Turn on a tile below"; font.family: ThemeBackend.fontFamily; font.pixelSize: ed.s(11); color: ThemeBackend.subtext0
            }
        }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Tiles fill the grid in this order, each in the first free spot it fits. Small is one cell, Wide two across, Tall two down, Big two by two."
            font.family: ThemeBackend.fontFamily; font.pixelSize: ed.s(11); color: ThemeBackend.subtext0
        }

        // ── one row per tile ──
        Repeater {
            model: ed.items
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: ed.s(46)
                radius: ed.s(12)
                color: Qt.alpha(ThemeBackend.surface1, row.modelData.on ? 0.45 : 0.2)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ed.s(12); anchors.rightMargin: ed.s(10)
                    spacing: ed.s(8)
                    Text { text: ed.icons[row.modelData.id]; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: ed.s(16); color: row.modelData.on ? ThemeBackend.mauve : ThemeBackend.overlay1 }
                    Text { Layout.fillWidth: true; text: ed.names[row.modelData.id]; font.family: ThemeBackend.fontFamily; font.pixelSize: ed.s(13); font.weight: Font.Bold; color: row.modelData.on ? ThemeBackend.text : ThemeBackend.subtext0 }
                    // place
                    Repeater {
                        model: [["󰁝", -1], ["󰁅", 1]]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool can: modelData[1] < 0 ? row.index > 0 : row.index < ed.items.length - 1
                            implicitWidth: ed.s(28); implicitHeight: ed.s(28); radius: width / 2
                            color: am.containsMouse && can ? Qt.alpha(ThemeBackend.mauve, 0.2) : "transparent"
                            opacity: can ? 1 : 0.3
                            Text { anchors.centerIn: parent; text: modelData[0]; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: ed.s(15); color: ThemeBackend.text }
                            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; enabled: parent.can; cursorShape: Qt.PointingHandCursor; onClicked: ed.move(row.index, parent.modelData[1]) }
                        }
                    }
                    // size
                    Switch {
                        implicitWidth: ed.s(250); implicitHeight: ed.s(30)
                        opacity: row.modelData.on ? 1 : 0.45
                        options: ["Small", "Wide", "Tall", "Big"]
                        currentIndex: ed.sizes.indexOf(row.modelData.size)
                        onValueChanged: function(i, v) { if (i >= 0 && ed.sizes[i] !== row.modelData.size) ed.change(row.index, "size", ed.sizes[i]); }
                    }
                    // shown
                    Toggle {
                        checked: row.modelData.on
                        onToggled: function(c) { ed.change(row.index, "on", c); }
                    }
                }
            }
        }

        XActionButton {
            Layout.alignment: Qt.AlignRight
            rootObj: ed.rootObj; label: "Reset layout"
            onClicked: ed.be.set(ed.key, ed.dflt)
        }
    }
}
