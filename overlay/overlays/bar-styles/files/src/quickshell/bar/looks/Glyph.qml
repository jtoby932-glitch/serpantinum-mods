import QtQuick
import QtQuick.Effects
import "../../"

// bar-styles: one icon (or short text) button for the bar designs. `pressed(button)` on click, `wheel(dy)` on scroll.
Item {
    id: g
    property string icon: ""
    property string text: ""
    property real size: Math.round(Scaler.s(32))
    property real iconSize: Math.round(Scaler.s(16))
    property color tint: ThemeBackend.text
    property color hoverTint: ThemeBackend.mauve
    property color hoverFill: Qt.alpha(ThemeBackend.mauve, 0.16)
    property real radius: g.size / 2
    property bool logo: false                      // draw Serpantinum's own logo (tinted) in place of the icon
    property bool lit: false                       // drawn as "on" (accent fill), e.g. a playing track
    readonly property bool hovered: ma.containsMouse
    signal pressed(int button)
    signal wheel(int dy)
    implicitWidth: g.size
    implicitHeight: g.size

    Rectangle {
        anchors.fill: parent
        anchors.margins: Math.round(Scaler.s(2))
        radius: g.radius
        color: g.lit ? Qt.alpha(ThemeBackend.mauve, 0.28) : (ma.containsMouse ? g.hoverFill : "transparent")
        scale: ma.pressed ? 0.9 : 1
        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on scale { NumberAnimation { duration: 120 } }
    }
    Image {
        id: logoImg
        visible: false
        anchors.centerIn: parent
        width: Math.round(g.iconSize * 1.25); height: width
        sourceSize: Qt.size(width * 2, height * 2)
        source: g.logo && Caching.serpantinumDir ? "file://" + Caching.serpantinumDir + "/assets/logo.svg" : ""
        smooth: true
    }
    MultiEffect {
        visible: g.logo
        source: logoImg
        anchors.fill: logoImg
        brightness: 1.0
        colorization: 1.0
        colorizationColor: ma.containsMouse || g.lit ? g.hoverTint : g.tint
        rotation: ma.containsMouse ? 18 : 0
        Behavior on rotation { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
        Behavior on colorizationColor { ColorAnimation { duration: 140 } }
    }
    Text {
        visible: !g.logo
        anchors.centerIn: parent
        text: g.icon !== "" ? g.icon : g.text
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: g.icon !== "" ? g.iconSize : Math.round(g.iconSize * 0.72)
        font.weight: g.icon !== "" ? Font.Normal : Font.Bold
        color: ma.containsMouse || g.lit ? g.hoverTint : g.tint
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => g.pressed(m.button)
        onWheel: w => g.wheel(w.angleDelta.y)
    }
}
