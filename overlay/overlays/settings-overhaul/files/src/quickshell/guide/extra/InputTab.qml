import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: keyboard and pointer settings (Hyprland input section).
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property var layoutCodes: ["us", "gb", "de", "fr", "es", "it", "nl", "be", "se", "no", "dk", "fi", "pl", "cz", "pt", "br", "ru", "ua", "tr", "jp", "kr", "us,ru", "us,de", "us,ua"]

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰌌"
            title: "Keyboard and mouse"
            subtitle: "Layout, key repeat, pointer speed and scrolling."
        }

        XSection { rootObj: tab.rootObj; text: "Keyboard" }
        SettingsBlob {
            XDropdownRow {
                rootObj: tab.rootObj
                settingId: "x_input.kb_layout"
                icon: "󰌌"
                title: "Keyboard layout"
                description: "Comma-separated layouts switch with Alt+Shift"
                searchKeywords: "keyboard layout language"
                labels: tab.layoutCodes
                values: tab.layoutCodes
                current: be.hv("input.kb_layout", "us")
                onPicked: function(v) { be.set("input.kb_layout", v); }
            }
            XNumberRow { rootObj: tab.rootObj; be: be; key: "input.repeat_rate"; fallback: 25; from: 10; to: 80; suffix: "/s"; icon: "󰑖"; title: "Repeat rate"; description: "Characters per second while a key is held"; searchKeywords: "key repeat rate" }
            XNumberRow { rootObj: tab.rootObj; be: be; key: "input.repeat_delay"; fallback: 600; from: 150; to: 1000; stepSize: 25; suffix: " ms"; icon: "󰔟"; title: "Repeat delay"; description: "How long to hold a key before it repeats"; searchKeywords: "key repeat delay" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "input.numlock_by_default"; fallback: false; icon: "󰎠"; title: "Num Lock on at login"; searchKeywords: "numlock" }
        }

        XSection { rootObj: tab.rootObj; text: "Mouse" }
        SettingsBlob {
            XSliderRow { rootObj: tab.rootObj; be: be; key: "input.sensitivity"; fallback: 0.0; from: -1.0; to: 1.0; stepSize: 0.05; format: function(v) { return (v > 0 ? "+" : "") + v.toFixed(2); }; icon: "󰍽"; title: "Pointer speed"; description: "0 is the mouse's own speed"; searchKeywords: "mouse sensitivity pointer speed" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "input.accel_profile"; fallback: "flat"; labels: ["Flat", "Adaptive"]; values: ["flat", "adaptive"]; icon: "󰳽"; title: "Acceleration"; description: "Flat is best for games; adaptive speeds up fast movements"; searchKeywords: "mouse acceleration flat adaptive" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "input.natural_scroll"; fallback: false; icon: "󰫀"; title: "Natural scrolling"; description: "Content follows your fingers, like a phone"; searchKeywords: "natural scroll reverse" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "input.follow_mouse"; fallback: 1; labels: ["Click", "Hover", "Loose"]; values: [0, 1, 2]; icon: "󰆽"; title: "Focus follows"; description: "Click: focus on click. Hover: focus moves with the pointer. Loose: hover, but keyboard stays until you click"; searchKeywords: "focus follows mouse hover click" }
        }
    }
}
