import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: settings that matter while gaming.
GuideTab {
    id: tab
    SerpBackend { id: be }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰊗"
            title: "Gaming"
            subtitle: "Variable refresh rate, latency and the Chroma colour shader during games."
            note: "FreeSync also has to be switched on in your monitor's own on-screen menu."
        }

        SettingsBlob {
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "misc.vrr"; fallback: 2; labels: ["Off", "Always", "Fullscreen"]; values: [0, 1, 2]; icon: "󰍹"; title: "Variable refresh rate"; description: "FreeSync/Adaptive Sync. Fullscreen only avoids flicker on the desktop"; searchKeywords: "vrr freesync adaptive sync gsync refresh" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "render.direct_scanout"; fallback: 2; labels: ["Off", "Always", "Games"]; values: [0, 1, 2]; icon: "󰡈"; title: "Direct scanout"; description: "Sends fullscreen frames straight to the monitor for lower latency"; searchKeywords: "direct scanout latency fullscreen" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "general.allow_tearing"; fallback: false; icon: "󰓅"; title: "Allow tearing"; description: "Lowest latency for games that ask for it, at the cost of screen tearing"; searchKeywords: "tearing immediate latency" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "gaming.chroma_pause"; fallback: true; icon: "󰏘"; title: "Pause Chroma in fullscreen games"; description: "Removes the colour shader while a game is fullscreen so VRR and direct scanout work, then puts it back"; searchKeywords: "chroma shader pause game vrr" }
        }

        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                icon: be.data && be.data.guardRunning ? "󰄬" : "󰅙"
                title: be.data && be.data.guardRunning ? "Chroma game watcher is running" : "Chroma game watcher is not running"
                description: "chroma-guard starts with the session and handles the pause above"
            }
        }
    }
}
