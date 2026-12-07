import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: XDG autostart entries (turning one off writes Hidden=true to ~/.config/autostart).
GuideTab {
    id: tab
    SerpBackend { id: be }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰐥"
            title: "Autostart"
            subtitle: "Apps that start by themselves when you log in."
            note: "These entries are shared by every session that runs XDG autostart. The shell's own helpers are not listed here."
        }

        SettingsBlob {
            Repeater {
                model: (be.data && be.data.autostart) ? be.data.autostart : []
                delegate: SettingsRow {
                    required property var modelData
                    rootObj: tab.rootObj
                    settingId: "x_autostart_" + modelData.id
                    icon: "󰐥"
                    title: modelData.name
                    description: modelData.comment !== "" ? modelData.comment : modelData.id
                    searchKeywords: "autostart startup login " + modelData.name
                    Toggle {
                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        checked: modelData.enabled
                        onToggled: function(c) { be.run(["autostart", modelData.id, c ? "on" : "off"], true); }
                    }
                }
            }
        }
    }
}
