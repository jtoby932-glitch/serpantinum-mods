import QtQuick
import "../../"

// popup-restyle: the settings window's bright outline (wallpaper accent colour) with a faint glow inside it, for any panel.
// Give it the panel's corner radii. A side whose two corners are square (it touches the bar or the
// screen edge) is pushed outside the panel, where the panel's clip hides it, so only the free,
// rounded edges show a line.
Item {
    id: o
    property var scaler: null
    property real topLeftRadius: 0
    property real topRightRadius: 0
    property real bottomLeftRadius: 0
    property real bottomRightRadius: 0
    anchors.fill: parent
    z: 100

    function s(v) { return o.scaler ? o.scaler.s(v) : Scaler.s(v); }
    readonly property real hide: Math.max(2, o.s(4)) * 3
    readonly property bool flatLeft: topLeftRadius < 1 && bottomLeftRadius < 1
    readonly property bool flatRight: topRightRadius < 1 && bottomRightRadius < 1
    readonly property bool flatTop: topLeftRadius < 1 && topRightRadius < 1
    readonly property bool flatBottom: bottomLeftRadius < 1 && bottomRightRadius < 1

    Item {
        id: box
        x: o.flatLeft ? -o.hide : 0
        y: o.flatTop ? -o.hide : 0
        width: o.width - x + (o.flatRight ? o.hide : 0)
        height: o.height - y + (o.flatBottom ? o.hide : 0)

        Rectangle {                     // faint glow just inside the line
            anchors.fill: parent
            anchors.margins: Math.max(1, o.s(2))
            color: "transparent"
            topLeftRadius: Math.max(0, o.topLeftRadius - anchors.margins)
            topRightRadius: Math.max(0, o.topRightRadius - anchors.margins)
            bottomLeftRadius: Math.max(0, o.bottomLeftRadius - anchors.margins)
            bottomRightRadius: Math.max(0, o.bottomRightRadius - anchors.margins)
            border.width: Math.max(2, o.s(4))
            border.color: Qt.alpha(ThemeBackend.mauve, 0.14)
        }
        Rectangle {                     // the line
            anchors.fill: parent
            color: "transparent"
            topLeftRadius: o.topLeftRadius
            topRightRadius: o.topRightRadius
            bottomLeftRadius: o.bottomLeftRadius
            bottomRightRadius: o.bottomRightRadius
            border.width: Math.max(2, o.s(2))
            border.color: Qt.alpha(ThemeBackend.mauve, 0.9)
        }
    }
}
