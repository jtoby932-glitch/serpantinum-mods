import QtQuick
import QtQuick.Layouts
import "../../"

// An accent button for the right side of a SettingsRow ("Open launcher", "Try it").
Rectangle {
    id: ab
    property var rootObj
    property string label: ""
    signal clicked()
    function s(v) { return ab.rootObj ? ab.rootObj.s(v) : v; }
    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
    implicitWidth: abTxt.implicitWidth + ab.s(28)
    implicitHeight: ab.s(34)
    radius: Math.min(ThemeBackend.borderRadius, ab.s(10))
    color: abMouse.containsMouse ? Qt.lighter(ThemeBackend.mauve, 1.1) : ThemeBackend.mauve
    Text { id: abTxt; anchors.centerIn: parent; text: ab.label; font.family: ThemeBackend.fontFamily; font.pixelSize: ab.s(13); font.weight: Font.Bold; color: ThemeBackend.crust }
    MouseArea { id: abMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ab.clicked() }
}
