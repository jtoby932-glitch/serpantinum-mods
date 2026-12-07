import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: Hyprland window look for the Serpantinum session.
GuideTab {
    id: tab
    SerpBackend { id: be }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰖲"
            title: "Windows"
            subtitle: "Gaps, corners, borders, blur and shadows. Changes apply instantly and only in the Serpantinum session."
        }

        XSection { rootObj: tab.rootObj; text: "Spacing and shape" }
        SettingsBlob {
            XNumberRow { rootObj: tab.rootObj; be: be; key: "general.gaps_in"; fallback: 4; from: 0; to: 40; suffix: " px"; icon: "󰕰"; title: "Inner gaps"; description: "Space between windows"; searchKeywords: "gaps inner spacing windows" }
            XNumberRow { rootObj: tab.rootObj; be: be; key: "general.gaps_out"; fallback: 6; from: 0; to: 60; suffix: " px"; icon: "󰹑"; title: "Outer gaps"; description: "Space between windows and the screen edge"; searchKeywords: "gaps outer edge margin" }
            XNumberRow { rootObj: tab.rootObj; be: be; key: "decoration.rounding"; fallback: 12; from: 0; to: 30; suffix: " px"; icon: "󰢡"; title: "Window corners"; description: "Corner radius of every window"; searchKeywords: "rounding corners radius" }
            XNumberRow { rootObj: tab.rootObj; be: be; key: "general.border_size"; fallback: 1; from: 0; to: 6; suffix: " px"; icon: "󰆞"; title: "Border width"; description: "The border follows your wallpaper's accent colour"; searchKeywords: "border width outline" }
        }

        XSection { rootObj: tab.rootObj; text: "Blur and shadows" }
        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "decoration.blur.enabled"; fallback: true; icon: "󰂵"; title: "Blur"; description: "Blur what is behind see-through windows and panels"; searchKeywords: "blur transparency glass" }
            XNumberRow { rootObj: tab.rootObj; be: be; key: "decoration.blur.size"; fallback: 8; from: 1; to: 20; icon: "󰃟"; title: "Blur radius"; description: "Larger is softer"; searchKeywords: "blur size radius" }
            XNumberRow { rootObj: tab.rootObj; be: be; key: "decoration.blur.passes"; fallback: 2; from: 1; to: 6; icon: "󰕮"; title: "Blur passes"; description: "More passes are smoother but cost more GPU time"; searchKeywords: "blur passes quality" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "decoration.shadow.enabled"; fallback: true; icon: "󰘷"; title: "Window shadows"; description: "A soft shadow under each window"; searchKeywords: "shadow drop" }
        }

        XSection { rootObj: tab.rootObj; text: "Unfocused windows" }
        SettingsBlob {
            XSliderRow { rootObj: tab.rootObj; be: be; key: "decoration.inactive_opacity"; fallback: 1.0; from: 0.5; to: 1.0; stepSize: 0.05; format: function(v) { return Math.round(v * 100) + "%"; }; icon: "󰗘"; title: "Unfocused opacity"; description: "See-through amount for windows you are not using"; searchKeywords: "inactive opacity transparency unfocused" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "decoration.dim_inactive"; fallback: false; icon: "󰃝"; title: "Dim unfocused windows"; description: "Darken windows that do not have focus"; searchKeywords: "dim inactive darken" }
        }
    }
}
