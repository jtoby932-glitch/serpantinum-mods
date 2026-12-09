import QtQuick

// The "refined finish" (Settings > look.finish): a crisp inner hairline and a thin light along the top edge, so a
// panel or tile reads as cut glass instead of a flat slab. Fills its parent; pass the parent's radius.
Item {
    id: sh
    property bool on: true
    property real radius: 0
    property color tint: "white"
    property real strength: 1.0
    property bool lit: true
    property real wash: 0.0
    visible: on
    anchors.fill: parent

    Rectangle {
        visible: sh.wash > 0
        anchors.fill: parent
        radius: sh.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(sh.tint.r, sh.tint.g, sh.tint.b, sh.wash) }
            GradientStop { position: 0.55; color: "transparent" }
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, sh.radius - 1)
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(sh.tint.r, sh.tint.g, sh.tint.b, 0.07 * sh.strength)
    }
    Rectangle {
        visible: sh.lit
        x: Math.min(Math.max(sh.radius * 0.85, parent.width * 0.08), parent.width * 0.4)
        width: Math.max(0, parent.width - 2 * x)
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(sh.tint.r, sh.tint.g, sh.tint.b, 0.38 * sh.strength) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
