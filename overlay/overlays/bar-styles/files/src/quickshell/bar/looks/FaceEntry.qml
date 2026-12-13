import QtQuick
import "../../"
import "../../reusables"

// bar-styles: one entry of the bar's module list (a single module, or a group the user made in Settings > Bar)
// drawn in a Claude bar design. `chrome` picks what the modules sit on:
//   islands: a floating capsule each · glass: nothing, a hairline between entries · rail: nothing, a dot between
//   ribbon: a dark well cut into the accent ribbon · neon: a dark box with a lit outline and corner ticks
Item {
    id: e
    property var bar
    property var ids: []
    property string chrome: "islands"
    property real across: 30
    property bool first: false
    property real intro: 1
    property int order: 0
    readonly property bool v: e.bar ? e.bar.isVertical : false
    readonly property real pad: e.chrome === "glass" || e.chrome === "rail" ? 0 : Math.round(Scaler.s(3))
    readonly property bool sep: !e.first && (e.chrome === "glass" || e.chrome === "rail")
    readonly property real sepLen: e.sep ? Math.round(Scaler.s(9)) : 0
    readonly property bool anyShown: {
        for (let i = 0; i < rep.count; i++) { let it = rep.itemAt(i); if (it && it.shown) return true; }
        return false;
    }
    readonly property real k: Math.max(0, Math.min(1, e.intro * 2.4 - e.order * 0.22))

    visible: e.anyShown
    implicitWidth: e.anyShown ? (e.v ? e.across : row.implicitWidth + e.pad * 2 + e.sepLen) : 0
    implicitHeight: e.anyShown ? (e.v ? row.implicitHeight + e.pad * 2 + e.sepLen : e.across) : 0
    opacity: e.k
    transform: Translate { x: e.v ? 0 : (1 - e.k) * -8; y: e.v ? (1 - e.k) * -8 : 0 }

    HoverHandler { id: hov }

    // the separator in front (glass, rail)
    Rectangle {
        visible: e.sep
        readonly property bool dot: e.chrome === "rail"
        width: e.v ? (dot ? Math.round(Scaler.s(3)) : e.across * 0.42) : (dot ? Math.round(Scaler.s(3)) : 1)
        height: e.v ? (dot ? Math.round(Scaler.s(3)) : 1) : (dot ? Math.round(Scaler.s(3)) : e.across * 0.42)
        radius: dot ? width / 2 : 0
        x: e.v ? (e.width - width) / 2 : (e.sepLen - width) / 2
        y: e.v ? (e.sepLen - height) / 2 : (e.height - height) / 2
        color: Qt.alpha(ThemeBackend.mauve, dot ? 0.55 : 0.28)
    }

    // islands: Serpantinum's own frosted wallpaper blur behind each capsule
    WallpaperBlur {
        visible: e.chrome === "islands"
        surfaceEnabled: e.chrome === "islands"
        standalone: true
        x: plate.x; y: plate.y; width: plate.width; height: plate.height
        radius: plate.radius
        scale: plate.scale
    }
    // what the modules sit on
    Rectangle {
        id: plate
        visible: e.chrome === "islands" || e.chrome === "ribbon" || e.chrome === "neon"
        x: e.v ? 0 : e.sepLen
        y: e.v ? e.sepLen : 0
        width: e.v ? e.width : e.width - e.sepLen
        height: e.v ? e.height - e.sepLen : e.height
        radius: e.chrome === "neon" ? Math.round(Scaler.s(4)) : Math.min(width, height) / 2
        color: e.chrome === "ribbon" ? Qt.alpha(ThemeBackend.crust, hov.hovered ? 0.9 : 0.8)
             : e.chrome === "neon" ? Qt.alpha(ThemeBackend.crust, 0.6)
             : Qt.alpha(ThemeBackend.base, hov.hovered ? 0.82 : 0.7)
        border.width: e.chrome === "ribbon" ? 0 : 1
        border.color: e.chrome === "neon" ? Qt.alpha(ThemeBackend.mauve, hov.hovered ? 0.95 : 0.5)
                    : Qt.alpha(ThemeBackend.mauve, hov.hovered ? 0.55 : 0.26)
        scale: e.chrome === "islands" ? 0.85 + 0.15 * e.k : 1
        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }
        // ribbon: an inner shadow along the top edge, so the well looks cut in
        Rectangle {
            visible: e.chrome === "ribbon"
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: Math.round(Scaler.s(1.5))
            border.color: Qt.alpha("#000000", 0.25)
        }
        // neon: corner ticks and a soft glow
        Repeater {
            model: e.chrome === "neon" ? 4 : 0
            delegate: Item {
                required property int index
                readonly property real t: Math.round(Scaler.s(6))
                width: t; height: t
                x: (index % 2) ? plate.width - t + 1 : -1
                y: (index > 1) ? plate.height - t + 1 : -1
                Rectangle { width: parent.t; height: 2; color: ThemeBackend.mauve; y: index > 1 ? parent.t - 2 : 0 }
                Rectangle { width: 2; height: parent.t; color: ThemeBackend.mauve; x: index % 2 ? parent.t - 2 : 0 }
            }
        }
        Rectangle {
            visible: e.chrome === "neon"
            z: -1
            anchors.fill: parent
            anchors.margins: -Math.round(Scaler.s(3))
            radius: parent.radius + Math.round(Scaler.s(3))
            color: "transparent"
            border.width: Math.round(Scaler.s(3))
            border.color: Qt.alpha(ThemeBackend.mauve, hov.hovered ? 0.22 : 0.08)
            Behavior on border.color { ColorAnimation { duration: 200 } }
        }
    }

    Grid {
        id: row
        x: e.v ? (e.width - width) / 2 : e.sepLen + e.pad
        y: e.v ? e.sepLen + e.pad : (e.height - height) / 2
        columns: e.v ? 1 : 100
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        Repeater {
            id: rep
            model: e.ids
            delegate: FaceSlot {
                required property var modelData
                bar: e.bar
                moduleId: String(modelData)
                inset: e.chrome !== "glass" && e.chrome !== "rail"
                fit: e.across - e.pad * 2 - (e.chrome === "glass" ? Math.round(Scaler.s(2)) : 0)
            }
        }
    }
}
