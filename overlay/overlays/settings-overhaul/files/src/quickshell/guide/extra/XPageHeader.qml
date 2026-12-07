import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"

// settings-overhaul: banner at the top of the extra pages (big icon, title, one line, optional note).
Rectangle {
    id: hdr
    property var rootObj
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string note: ""
    function s(v) { return hdr.rootObj ? hdr.rootObj.s(v) : v; }
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + s(36)
    radius: Math.min(ThemeBackend.borderRadius + s(6), s(22))
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: Qt.alpha(ThemeBackend.surface1, 0.75) }
        GradientStop { position: 1.0; color: Qt.alpha(ThemeBackend.surface0, 0.35) }
    }
    border.width: 1
    border.color: Qt.alpha(ThemeBackend.mauve, 0.3)

    Text {
        anchors.right: parent.right
        anchors.rightMargin: hdr.s(18)
        anchors.verticalCenter: parent.verticalCenter
        text: hdr.icon
        font.family: ThemeBackend.iconFont
        font.pixelSize: hdr.s(84)
        color: Qt.alpha(ThemeBackend.text, 0.06)
    }

    RowLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: hdr.s(18)
        anchors.rightMargin: hdr.s(18)
        spacing: hdr.s(16)

        Rectangle {
            Layout.preferredWidth: hdr.s(52)
            Layout.preferredHeight: hdr.s(52)
            radius: hdr.s(16)
            color: ThemeBackend.mauve
            Text {
                anchors.centerIn: parent
                text: hdr.icon
                font.family: ThemeBackend.iconFont
                font.pixelSize: hdr.s(26)
                color: ThemeBackend.crust
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: hdr.s(3)
            Text {
                text: hdr.title
                font.family: ThemeBackend.fontFamily
                font.pixelSize: hdr.s(22)
                font.bold: true
                color: ThemeBackend.text
            }
            Text {
                Layout.fillWidth: true
                text: hdr.subtitle
                wrapMode: Text.WordWrap
                font.family: ThemeBackend.fontFamily
                font.pixelSize: hdr.s(12)
                color: ThemeBackend.subtext0
            }
            Text {
                Layout.fillWidth: true
                visible: hdr.note !== ""
                text: hdr.note
                wrapMode: Text.WordWrap
                font.family: ThemeBackend.fontFamily
                font.pixelSize: hdr.s(11)
                font.italic: true
                color: ThemeBackend.subtext1
            }
        }
    }
}
