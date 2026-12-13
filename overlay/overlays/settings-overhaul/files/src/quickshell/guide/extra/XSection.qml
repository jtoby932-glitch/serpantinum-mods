import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"

// settings-overhaul: group heading between cards: bold, in the wallpaper accent, with a short bar
// before it and a faint rule after, so each group is easy to spot.
RowLayout {
    id: sec
    property var rootObj
    property string text: ""
    function s(v) { return sec.rootObj ? sec.rootObj.s(v) : v; }
    Layout.fillWidth: true
    Layout.topMargin: s(14)
    Layout.bottomMargin: s(2)
    Layout.leftMargin: s(4)
    spacing: s(10)

    Rectangle {
        Layout.preferredWidth: sec.s(4)
        Layout.preferredHeight: sec.s(18)
        radius: width / 2
        color: Qt.alpha(ThemeBackend.mauve, 0.65)
    }
    Text {
        text: sec.text
        font.family: ThemeBackend.fontFamily
        font.pixelSize: sec.s(15)
        font.bold: true
        font.letterSpacing: 0.2
        color: ThemeBackend.text
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.alignment: Qt.AlignVCenter
        color: Qt.alpha(ThemeBackend.text, 0.07)
    }
}
