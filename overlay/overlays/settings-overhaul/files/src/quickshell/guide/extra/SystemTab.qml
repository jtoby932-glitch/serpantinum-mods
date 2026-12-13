import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: power profile, /home snapshots and the state of the local patches.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property var profiles: ["power-saver", "balanced", "performance"]

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰍛"
            title: "System"
            subtitle: "Power, backups and the local changes made to this shell."
        }

        XSection { rootObj: tab.rootObj; text: "This window" }
        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.shooting_stars"; fallback: true; icon: "󱡂"; title: "Shooting stars"; description: "Stars falling behind the settings pages. They only move while this window is open"; searchKeywords: "shooting stars falling animation background" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.settings_aurora"; fallback: true; icon: "󰙴"; title: "Aurora glow"; description: "Slowly drifting wallpaper colours behind settings, independent of shooting stars"; searchKeywords: "aurora glow atmosphere background animation" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.popup_stars"; fallback: true; icon: "󰙴"; title: "Shooting stars in popups"; description: "The launcher, quick settings, calendar, volume, network, music and clipboard. Only moving while a popup is open"; searchKeywords: "shooting stars popups launcher animation" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.settings_scroll"; fallback: 4.0; labels: ["Normal", "Quick", "Fast", "Very fast"]; values: [1.0, 2.5, 4.0, 6.0]; controlWidth: tab.rootObj.s(380); icon: "󰍽"; title: "Scroll speed"; description: "How far one mouse-wheel step moves the settings pages"; searchKeywords: "scroll speed wheel fast" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.settings_rows"; fallback: "grouped"; labels: ["Grouped", "Cards"]; values: ["grouped", "cards"]; controlWidth: tab.rootObj.s(240); icon: "󰕰"; title: "Rows"; description: "Grouped: each section's settings share one panel with thin lines between them. Cards: every setting is its own card"; searchKeywords: "settings rows grouped cards look clean layout" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.settings_cards"; fallback: "compact"; labels: ["Compact", "Large"]; values: ["compact", "large"]; controlWidth: tab.rootObj.s(240); icon: "󰋩"; title: "Style pictures"; description: "The previews on the Look pages for the bar, dock, island, on-screen display and Super menu. Compact fits three across; Large shows two"; searchKeywords: "settings style pictures previews cards size compact large" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.finish"; fallback: "refined"; labels: ["Refined", "Original"]; values: ["refined", "original"]; controlWidth: tab.rootObj.s(240); icon: "󰔎"; title: "Edge finish"; description: "Refined gives this window, the launcher styles, every Super menu style and the Chroma panel crisp hairline edges with a light along the top (plus the Chroma panel's sliding tabs and card layout). Original keeps the flat edges they came with"; searchKeywords: "border edge outline finish sheen sharp crisp glass" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.popup_motion"; fallback: "glide"; labels: ["Glide", "Classic"]; values: ["glide", "classic"]; controlWidth: tab.rootObj.s(240); icon: "󰑮"; title: "Panel motion"; description: "How this window and the bar's panels (network, volume, music, wallpaper) open. Glide rises and comes into focus from a soft blur; Classic is the original quick zoom and fade"; searchKeywords: "panel popup animation motion open close glide classic blur" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.settings_locked"; fallback: false; icon: "󰌾"; title: "Lock the settings window in place"; description: "Keeps this window centred so dragging the background can't move it. Off lets you drag it anywhere, and it remembers where you left it"; searchKeywords: "lock settings window position drag move pin centre" }
        }

        XSection { rootObj: tab.rootObj; text: "Notifications" }
        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.notif_history"; fallback: true; icon: "󰂚"; title: "Keep notifications after a restart"; description: "The notification centre (Super+Shift+N) remembers the last 3 days, up to 60, in your cache folder. Restored ones have no action buttons. Turning this off deletes the saved copy"; searchKeywords: "notification history keep restart save centre" }
        }

        XSection { rootObj: tab.rootObj; text: "Power" }
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_power_profile"
                icon: "󰓅"
                title: "Power profile"
                description: "Performance raises clocks for games; Power saver is quieter and cooler"
                searchKeywords: "power profile performance balanced saver battery"
                Switch {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    implicitWidth: tab.rootObj.s(330)
                    implicitHeight: tab.rootObj.s(32)
                    options: ["Power saver", "Balanced", "Performance"]
                    currentIndex: be.data ? tab.profiles.indexOf(be.data.power) : -1
                    onValueChanged: function(i, v) { if (be.data && tab.profiles[i] !== be.data.power) be.run(["power", tab.profiles[i]], true); }
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Backups" }
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_snapshots"
                icon: "󰁯"
                title: "Home folder snapshots"
                description: (be.data && be.data.snapshots) ? (be.data.snapshots.count + " snapshots, kept hourly and daily by snapper" + (be.data.snapshots.latest !== "" ? ". Latest: " + be.data.snapshots.latest : "")) : "Loading"
                searchKeywords: "snapshot backup snapper home restore"
                ClickButton {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    Layout.preferredHeight: tab.rootObj.s(32)
                    horizontalPadding: tab.rootObj.s(14)
                    cornerRadius: tab.rootObj.s(16)
                    accentColor: ThemeBackend.blue
                    buttonIcon: "󰄄"
                    buttonText: "Take one now"
                    onClicked: be.run(["snapshot"], true)
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Local patches to Serpantinum" }
        SettingsBlob {
            Repeater {
                model: (be.data && Array.isArray(be.data.overlays)) ? be.data.overlays : []
                delegate: SettingsRow {
                    required property var modelData
                    readonly property var parts: String(modelData || "").trim().split(/\s+/)
                    rootObj: tab.rootObj
                    icon: parts[1] === "applied" ? "󰄬" : "󰀦"
                    title: parts[0]
                    description: parts.slice(1).join(" ")
                }
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_overhaul_revert"
                icon: "󰕌"
                title: "Undo this settings redesign"
                description: "Run  serp-overlay revert settings-overhaul  in a terminal. Patches are re-applied automatically after Serpantinum updates."
                searchKeywords: "revert undo redesign overlay patch"
            }
        }
    }
}
