import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: default application per file type (xdg-mime).
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property var cats: (be.data && be.data.apps) ? Object.keys(be.data.apps) : []
    readonly property var icons: ({ browser: "󰖟", editor: "󰷈", images: "󰋩", video: "󰕧", music: "󰝚", pdf: "󰈦", archive: "󰀼" })

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰀻"
            title: "Default apps"
            subtitle: "What opens when you click a link or a file."
            note: "The file manager is chosen per session automatically (Ski in Serpantinum, Dolphin in Caelestia)."
        }

        SettingsBlob {
            Repeater {
                model: tab.cats
                delegate: XDropdownRow {
                    required property var modelData
                    readonly property var info: be.data.apps[modelData]
                    rootObj: tab.rootObj
                    settingId: "x_app_" + modelData
                    icon: tab.icons[modelData] || "󰀻"
                    title: info.label
                    description: "Now: " + info.currentName
                    searchKeywords: "default app " + info.label
                    controlWidth: tab.rootObj.s(260)
                    labels: info.options.map(o => o.name)
                    values: info.options.map(o => o.id)
                    current: info.current
                    onPicked: function(v) { be.run(["app", modelData, v], true); }
                }
            }
        }
    }
}
