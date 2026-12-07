import QtQuick
import "../"

// island: a text button for activity events ("+5 min", "Open", "Skip break").
Item {
    id: tb
    property string label: ""
    property bool filled: false
    signal clicked()
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width: tbt.implicitWidth + Math.round(Scaler.s(22)); height: Math.round(Scaler.s(30))
    Rectangle {
        anchors.fill: parent; radius: height / 2
        color: tb.filled ? ThemeBackend.mauve : (tbm.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.22) : Qt.alpha(ThemeBackend.mauve, 0.1))
        border.width: tb.filled ? 0 : 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.4)
    }
    Text { id: tbt; anchors.centerIn: parent; text: tb.label; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(Scaler.s(11)); font.weight: Font.Black; color: tb.filled ? ThemeBackend.crust : ThemeBackend.text }
    MouseArea { id: tbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tb.clicked() }
}
