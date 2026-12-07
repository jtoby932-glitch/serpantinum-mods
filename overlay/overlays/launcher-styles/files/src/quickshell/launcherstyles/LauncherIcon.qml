import QtQuick
import "../"

// An app's icon, or a font glyph for everything else (settings, files, maths...)
Item {
    id: ic
    property string icon: ""
    property string glyph: ""
    property color glyphColor: ThemeBackend.text
    readonly property bool emoji: ic.glyph !== "" && ic.glyph.codePointAt(0) < 0xF0000 && ic.glyph.codePointAt(0) > 0x2000
    Image {
        id: img
        anchors.fill: parent
        property bool failed: false
        source: ic.glyph === "" && ic.icon !== "" ? AppMatcher.iconSource(ic.icon) : ""
        sourceSize: Qt.size(128, 128)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
        visible: source !== "" && status === Image.Ready && !failed
        onStatusChanged: if (status === Image.Error) failed = true
        onSourceChanged: failed = false
    }
    Text {
        anchors.centerIn: parent
        visible: !img.visible
        text: ic.glyph !== "" ? ic.glyph : "󰵆"
        font.family: ic.emoji ? "Noto Color Emoji" : "Symbols Nerd Font"
        font.pixelSize: ic.height * (ic.emoji ? 0.78 : 0.7)
        color: ic.glyphColor
    }
}
