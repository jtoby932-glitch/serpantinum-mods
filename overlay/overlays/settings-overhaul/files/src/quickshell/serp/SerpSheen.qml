import QtQuick
import ".."   // SerpLook lives in the root module

// The "refined finish" (look.finish): a crisp inner hairline plus a thin light catching the top edge, laid over a
// panel, card or tile so it reads as cut glass rather than a flat slab. Fill its parent (or anchor it to the shape)
// and pass the shape's radius. Draws nothing when look.finish = original.
Item {
    id: sh
    property real radius: 0
    property color tint: "white"
    property real strength: 1.0          // 0..1+, how bright the edge light is
    property bool lit: true              // the top edge light; false = hairline only
    property real wash: 0.0              // > 0: a soft light falling from the top edge into the shape (depth)
    visible: SerpLook.finishRefined
    anchors.fill: parent

    Rectangle {
        visible: sh.wash > 0
        anchors.fill: parent
        radius: sh.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(sh.tint, sh.wash) }
            GradientStop { position: 0.55; color: "transparent" }
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, sh.radius - 1)
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(sh.tint, 0.07 * sh.strength)
    }
    Rectangle {
        visible: sh.lit
        x: Math.max(sh.radius * 0.85, parent.width * 0.08)
        width: Math.max(0, parent.width - 2 * x)
        y: 0
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.alpha(sh.tint, 0.38 * sh.strength) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
