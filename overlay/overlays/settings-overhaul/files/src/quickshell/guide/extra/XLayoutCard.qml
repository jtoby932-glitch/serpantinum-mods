import QtQuick
import QtQuick.Layouts
import "../../"

// settings-overhaul: one tiling mode on the Tiling page. The little screen shows where windows go;
// hover it and windows open one by one (1 -> 4), re-tiling the way Hyprland does.
Rectangle {
    id: card
    property var rootObj
    property string title: ""
    property string description: ""
    property string kind: "dwindle"     // dwindle | master | scrolling | monocle | float
    property string side: "left"        // master: left/right/top/bottom/center; scrolling: right/down
    property real mfact: 0.55
    property real column: 0.5
    property real ratio: 0.5            // dwindle: share of each split kept by the left/top part (0.618 = golden)
    property bool mirrored: false       // dwindle: new windows go left/top, so the spiral turns the other way
    property bool newMain: false        // master: the newest window takes the main spot
    property bool centerAlways: false   // master center: stays centred with only one other window
    property bool selected: false
    signal picked()

    function s(v) { return card.rootObj ? card.rootObj.s(v) : v; }

    implicitHeight: col.implicitHeight + s(24)
    radius: Math.min(ThemeBackend.borderRadius + s(4), s(18))
    color: hover.hovered ? Qt.alpha(ThemeBackend.surface1, 0.6) : Qt.alpha(ThemeBackend.surface0, 0.55)
    border.width: card.selected ? Math.max(2, s(2)) : 1
    border.color: card.selected ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, hover.hovered ? 0.35 : 0.1)
    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on border.color { ColorAnimation { duration: 160 } }

    // ---- where n windows go, as [x, y, w, h] fractions of the screen (window 1 first)
    function rects(n) {
        let out = [];
        if (card.kind === "dwindle") {
            // measured against Hyprland on a 16:9 screen: a space wider than tall splits side by side,
            // the left/top part gets `ratio`; the older window keeps the right/bottom part when mirrored
            const f = card.ratio;
            let a = [0, 0, 1, 1];
            for (let i = 0; i < n; i++) {
                if (i === n - 1) { out.push(a); break; }
                const side = a[2] * 16 / 9 > a[3];
                const first = side ? [a[0], a[1], a[2] * f, a[3]] : [a[0], a[1], a[2], a[3] * f];
                const second = side ? [a[0] + a[2] * f, a[1], a[2] * (1 - f), a[3]] : [a[0], a[1] + a[3] * f, a[2], a[3] * (1 - f)];
                if (card.mirrored) { out.push(second); a = first; } else { out.push(first); a = second; }
            }
        } else if (card.kind === "master") {
            const m = card.mfact;
            if (n === 1) return [[0, 0, 1, 1]];
            const k = n - 1;
            let o = card.side;
            if (o === "center" && k < 2 && !card.centerAlways) o = "left";
            if (o === "left" || o === "right") {
                const mx = o === "left" ? 0 : 1 - m, sx = o === "left" ? m : 0;
                out.push([mx, 0, m, 1]);
                for (let i = 0; i < k; i++) out.push([sx, i / k, 1 - m, 1 / k]);
                if (card.newMain) out.push(out.shift());   // newest is main, the older ones keep their order in the stack
            } else if (o === "top" || o === "bottom") {
                const my = o === "top" ? 0 : 1 - m, sy = o === "top" ? m : 0;
                out.push([0, my, 1, m]);
                for (let i = 0; i < k; i++) out.push([i / k, sy, 1 / k, 1 - m]);
            } else {            // center: stack windows alternate left, right, left, ...
                const sw = (1 - m) / 2;
                out.push([sw, 0, m, 1]);
                const left = Math.ceil(k / 2), right = Math.floor(k / 2);
                let li = 0, ri = 0;
                for (let i = 0; i < k; i++) {
                    if (i % 2 === 0) { out.push([0, li / left, sw, 1 / left]); li++; }
                    else { out.push([1 - sw, ri / right, sw, 1 / right]); ri++; }
                }
            }
        } else if (card.kind === "scrolling") {
            const c = card.column, down = card.side === "down";
            const total = n * c, shift = Math.max(0, total - 1);   // the newest stays in view
            for (let i = 0; i < n; i++) {
                const p = i * c - shift;
                out.push(down ? [0, p, 1, c] : [p, 0, c, 1]);
            }
        } else if (card.kind === "float") {   // free windows, each where it opened
            const spots = [[0.06, 0.08, 0.5, 0.58], [0.4, 0.16, 0.46, 0.5], [0.16, 0.4, 0.44, 0.5], [0.5, 0.44, 0.42, 0.48]];
            for (let i = 0; i < n; i++) out.push(spots[i]);
        } else {                // monocle: all full size, the newest on top, older ones peek out behind
            for (let i = 0; i < n; i++) {
                const back = n - 1 - i;
                out.push([0.04 * back, -0.04 * back, 1, 1]);
            }
        }
        return out;
    }

    property int shown: 4
    readonly property var layoutNow: card.rects(card.shown)
    Timer {
        interval: 650
        repeat: true
        running: hover.hovered
        onRunningChanged: card.shown = running ? 1 : 4
        onTriggered: card.shown = card.shown >= 4 ? 1 : card.shown + 1
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: card.picked() }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: card.s(12)
        spacing: card.s(8)

        // the screen
        Rectangle {
            id: screen
            Layout.fillWidth: true
            Layout.preferredHeight: width * 0.5625
            radius: card.s(8)
            color: Qt.alpha(ThemeBackend.crust, 0.6)
            border.width: 1
            border.color: Qt.alpha(ThemeBackend.text, 0.12)
            clip: true

            Item {
                id: area
                anchors.fill: parent
                anchors.margins: card.s(5)

                Repeater {
                    model: 4
                    delegate: Rectangle {
                        required property int index
                        readonly property var r: index < card.layoutNow.length ? card.layoutNow[index] : null
                        readonly property real g: card.s(2.5)
                        visible: opacity > 0.01
                        opacity: r ? (card.kind === "monocle" && index < card.shown - 1 ? 0.6 : 1) : 0
                        x: r ? r[0] * area.width + g / 2 : area.width / 2
                        y: r ? r[1] * area.height + g / 2 : area.height / 2
                        width: r ? Math.max(0, r[2] * area.width - g) : 0
                        height: r ? Math.max(0, r[3] * area.height - g) : 0
                        z: index
                        radius: card.s(4)
                        // solid fills (tinted), so overlapping windows in monocle hide what is behind them
                        color: Qt.tint(ThemeBackend.surface0, index === (card.newMain ? card.shown - 1 : 0) && card.kind === "master"
                               ? Qt.alpha(card.selected ? ThemeBackend.mauve : ThemeBackend.text, card.selected ? 0.55 : 0.36)
                               : Qt.alpha(card.selected ? ThemeBackend.mauve : ThemeBackend.text, card.selected ? 0.3 : 0.18))
                        border.width: index === card.shown - 1 ? Math.max(1, card.s(1.5)) : 0
                        border.color: Qt.alpha(ThemeBackend.mauve, 0.95)
                        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        Text {
                            anchors.centerIn: parent
                            visible: parent.width > card.s(12) && parent.height > card.s(12)
                                     && (card.kind !== "monocle" || index === card.shown - 1)
                            text: index + 1
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: card.s(11)
                            font.bold: true
                            color: ThemeBackend.text
                        }
                    }
                }
            }

            // scrolling: arrow showing which way the row continues
            Text {
                visible: card.kind === "scrolling"
                anchors.left: card.side === "down" ? undefined : parent.left
                anchors.top: card.side === "down" ? parent.top : undefined
                anchors.horizontalCenter: card.side === "down" ? parent.horizontalCenter : undefined
                anchors.verticalCenter: card.side === "down" ? undefined : parent.verticalCenter
                anchors.margins: card.s(2)
                text: card.side === "down" ? "󰁝" : "󰁍"
                font.family: ThemeBackend.iconFont
                font.pixelSize: card.s(14)
                color: Qt.alpha(ThemeBackend.text, 0.7)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: card.s(6)
            Text {
                Layout.fillWidth: true
                text: card.title
                elide: Text.ElideRight
                font.family: ThemeBackend.fontFamily
                font.pixelSize: card.s(13)
                font.bold: true
                color: ThemeBackend.text
            }
            Rectangle {
                visible: card.selected
                implicitWidth: card.s(18)
                implicitHeight: card.s(18)
                radius: width / 2
                color: ThemeBackend.mauve
                Text {
                    anchors.centerIn: parent
                    text: "󰄬"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: card.s(12)
                    color: ThemeBackend.crust
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: card.description
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.family: ThemeBackend.fontFamily
            font.pixelSize: card.s(11)
            color: ThemeBackend.subtext0
        }
    }
}
