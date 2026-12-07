import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: animation speed and styles (curves come from serpantinum-look.lua).
GuideTab {
    id: tab
    SerpBackend { id: be }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰑮"
            title: "Motion"
            subtitle: "How windows and workspaces move. Uses the eased curves set up for Serpantinum."
        }

        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "motion.enabled"; fallback: true; icon: "󰑮"; title: "Animations"; description: "Turn off for instant, motion-free changes"; searchKeywords: "animations motion reduce" }
            XSliderRow { rootObj: tab.rootObj; be: be; key: "motion.speed"; fallback: 1.0; from: 0.5; to: 2.0; stepSize: 0.1; format: function(v) { return v.toFixed(1) + "x"; }; icon: "󰓅"; title: "Speed"; description: "1.0x is the default; higher is faster"; searchKeywords: "animation speed fast slow" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "motion.window_style"; fallback: "popin"; labels: ["Pop in", "Slide", "Shrink"]; values: ["popin", "slide", "gnomed"]; icon: "󰖯"; title: "Windows open with"; description: "The effect when a window appears or closes"; searchKeywords: "window open animation style popin slide" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "motion.workspace_style"; fallback: "slide"; labels: ["Slide", "Vertical", "Fade", "Slide + fade"]; values: ["slide", "slidevert", "fade", "slidefade 20%"]; icon: "󰕰"; title: "Workspace switch"; description: "The effect when you change workspace"; searchKeywords: "workspace switch animation slide fade" }
        }
    }
}
