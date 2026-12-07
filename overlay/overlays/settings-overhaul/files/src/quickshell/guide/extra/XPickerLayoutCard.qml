import QtQuick
import QtQuick.Layouts
import "../../"

// wallpaper-studio: one wallpaper picker layout on Settings > Theme > Wallpaper picker. The little screen
// sketches the layout; hover it and the selection walks along the thumbnails. Click to use it.
Rectangle {
    id: card
    property var rootObj
    property string kind: "studio"      // studio | showcase | compact | grid | gallery | classic
    property string title: ""
    property string description: ""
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

    // [x, y, w, h, kind] as fractions of the mini screen. kind: f = panel, p = big preview, t = thumbnail,
    // l = text line, a = accent button
    readonly property var parts: {
        let o = [];
        function thumbs(x0, y0, w, h, cols, rows, gap) {
            let tw = (w - gap * (cols - 1)) / cols, tH = (h - gap * (rows - 1)) / rows;
            for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) o.push([x0 + c * (tw + gap), y0 + r * (tH + gap), tw, tH, "t"]);
        }
        switch (card.kind) {
        case "studio":
            o.push([0.06, 0.08, 0.88, 0.84, "f"]);
            o.push([0.09, 0.2, 0.36, 0.3, "p"]);
            o.push([0.09, 0.54, 0.2, 0.035, "l"]);
            o.push([0.09, 0.61, 0.28, 0.05, "l"]);
            o.push([0.09, 0.7, 0.36, 0.07, "a"]);
            thumbs(0.49, 0.2, 0.42, 0.66, 3, 4, 0.015);
            break;
        case "showcase":
            o.push([0.06, 0.08, 0.88, 0.84, "f"]);
            o.push([0.09, 0.18, 0.82, 0.5, "p"]);
            o.push([0.12, 0.56, 0.18, 0.04, "l"]);
            o.push([0.74, 0.58, 0.14, 0.06, "a"]);
            thumbs(0.09, 0.72, 0.82, 0.15, 5, 1, 0.015);
            break;
        case "compact":
            o.push([0.14, 0.52, 0.72, 0.4, "f"]);
            o.push([0.17, 0.6, 0.09, 0.07, "p"]);
            o.push([0.28, 0.62, 0.16, 0.035, "l"]);
            o.push([0.72, 0.6, 0.11, 0.06, "a"]);
            thumbs(0.17, 0.72, 0.66, 0.15, 5, 1, 0.015);
            break;
        case "grid":
            thumbs(0.08, 0.16, 0.84, 0.74, 4, 4, 0.02);
            break;
        case "gallery":
            for (let i = -3; i <= 3; i++) {
                let big = i === 0, w = big ? 0.2 : 0.1, h = big ? 0.42 : 0.3;
                o.push([0.5 + (i === 0 ? 0 : Math.sign(i) * (0.165 + (Math.abs(i) - 1) * 0.115)) - w / 2, 0.5 - h / 2, w, h, "t"]);
            }
            break;
        default: // classic
            for (let j = -3; j <= 3; j++) {
                let bigC = j === 0, wC = bigC ? 0.24 : 0.09;
                o.push([0.5 + (j === 0 ? 0 : Math.sign(j) * (0.17 + (Math.abs(j) - 1) * 0.1)) - wC / 2, 0.36, wC, 0.3, "t"]);
            }
        }
        return o;
    }
    readonly property var thumbIdx: {
        let out = [];
        for (let i = 0; i < card.parts.length; i++) if (card.parts[i][4] === "t") out.push(i);
        return out;
    }
    property int walk: 0
    Timer {
        interval: 420; repeat: true
        running: hover.hovered
        onTriggered: card.walk = (card.walk + 1) % Math.max(1, card.thumbIdx.length)
        onRunningChanged: if (!running) card.walk = 0
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: card.s(12)
        spacing: card.s(10)

        Rectangle {
            id: screen
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(width * 9 / 16)
            radius: Math.min(ThemeBackend.borderRadius, card.s(10))
            color: Qt.alpha(ThemeBackend.crust, 0.7)
            clip: true
            // a faint "wallpaper" wash
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(ThemeBackend.mauve, 0.16) }
                GradientStop { position: 1; color: Qt.alpha(ThemeBackend.crust, 0.85) }
            }
            Repeater {
                model: card.parts.length
                delegate: Rectangle {
                    id: part
                    required property int index
                    readonly property var d: card.parts[part.index]
                    readonly property bool sel: d[4] === "t" && card.thumbIdx.length > 0 && card.thumbIdx[card.walk] === part.index
                    x: d[0] * screen.width; y: d[1] * screen.height
                    width: d[2] * screen.width; height: d[3] * screen.height
                    radius: d[4] === "f" ? card.s(6) : card.s(2.5)
                    color: d[4] === "f" ? Qt.alpha(ThemeBackend.base, 0.85)
                         : d[4] === "p" ? Qt.alpha(ThemeBackend.mauve, 0.45)
                         : d[4] === "a" ? ThemeBackend.mauve
                         : d[4] === "l" ? Qt.alpha(ThemeBackend.text, 0.35)
                         : Qt.alpha(ThemeBackend.text, sel ? 0.5 : 0.2)
                    border.width: sel ? Math.max(1, card.s(1.5)) : (d[4] === "f" ? 1 : 0)
                    border.color: sel ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, 0.4)
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: card.s(6)
            Text {
                text: card.title
                font.family: ThemeBackend.fontFamily; font.pixelSize: card.s(14); font.weight: Font.Bold
                color: card.selected ? ThemeBackend.mauve : ThemeBackend.text
            }
            Item { Layout.fillWidth: true }
            Text {
                visible: card.selected
                text: "󰄬"
                font.family: "Symbols Nerd Font"; font.pixelSize: card.s(14)
                color: ThemeBackend.mauve
            }
        }
        Text {
            Layout.fillWidth: true
            text: card.description
            wrapMode: Text.WordWrap
            font.family: ThemeBackend.fontFamily; font.pixelSize: card.s(12)
            color: ThemeBackend.subtext0
        }
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: card.picked() }
}
