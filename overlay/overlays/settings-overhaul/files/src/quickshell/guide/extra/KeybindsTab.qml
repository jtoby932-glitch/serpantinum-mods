import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: read-only list of the shortcuts in ~/.config/hypr/config/keybinds.lua.
GuideTab {
    id: tab
    SerpBackend { id: be }
    property string filter: ""
    readonly property var binds: {
        let all = (be.data && be.data.keybinds) ? be.data.keybinds : [];
        let f = tab.filter.trim().toLowerCase();
        if (f === "") return all;
        return all.filter(b => (b.keys + " " + b.action).toLowerCase().indexOf(f) >= 0);
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰌓"
            title: "Keybinds"
            subtitle: "Every shortcut in the Serpantinum session. SUPER is the Windows key."
            note: "To change one, edit ~/.config/hypr/config/keybinds.lua; this list updates when you reopen the page."
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: tab.rootObj.s(40)
            radius: height / 2
            color: Qt.alpha(ThemeBackend.surface0, 0.55)
            border.width: 1
            border.color: filterInput.activeFocus ? Qt.alpha(ThemeBackend.text, 0.4) : Qt.alpha(ThemeBackend.text, 0.07)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: tab.rootObj.s(16)
                anchors.rightMargin: tab.rootObj.s(16)
                spacing: tab.rootObj.s(10)
                Text {
                    text: "󰍉"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: tab.rootObj.s(16)
                    color: ThemeBackend.subtext0
                }
                TextInput {
                    id: filterInput
                    Layout.fillWidth: true
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: tab.rootObj.s(13)
                    color: ThemeBackend.text
                    selectionColor: Qt.alpha(ThemeBackend.text, 0.3)
                    clip: true
                    onTextChanged: tab.filter = text
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: filterInput.text === ""
                        text: "Filter shortcuts, e.g. \"terminal\" or \"SUPER + Q\""
                        font: filterInput.font
                        color: ThemeBackend.subtext0
                    }
                }
                Text {
                    text: tab.binds.length + " shortcuts"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: tab.rootObj.s(11)
                    color: ThemeBackend.subtext0
                }
            }
        }

        SettingsBlob {
            Repeater {
                model: tab.binds
                delegate: SettingsRow {
                    required property var modelData
                    rootObj: tab.rootObj
                    title: modelData.action
                    icon: "󰌌"
                    titleBold: false
                    RowLayout {
                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        spacing: tab.rootObj.s(4)
                        Repeater {
                            model: String(modelData.keys).split(" + ")
                            delegate: Rectangle {
                                required property var modelData
                                implicitWidth: keyText.implicitWidth + tab.rootObj.s(16)
                                implicitHeight: tab.rootObj.s(26)
                                radius: tab.rootObj.s(7)
                                color: Qt.alpha(ThemeBackend.surface2, 0.6)
                                border.width: 1
                                border.color: Qt.alpha(ThemeBackend.text, 0.12)
                                Text {
                                    id: keyText
                                    anchors.centerIn: parent
                                    text: modelData
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: tab.rootObj.s(11)
                                    font.bold: true
                                    color: ThemeBackend.text
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
