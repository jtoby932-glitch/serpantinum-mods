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
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.popup_stars"; fallback: true; icon: "󰙴"; title: "Shooting stars in popups"; description: "The launcher, quick settings, calendar, volume, network, music and clipboard. Only moving while a popup is open"; searchKeywords: "shooting stars popups launcher animation" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.settings_scroll"; fallback: 4.0; labels: ["Normal", "Quick", "Fast", "Very fast"]; values: [1.0, 2.5, 4.0, 6.0]; controlWidth: tab.rootObj.s(380); icon: "󰍽"; title: "Scroll speed"; description: "How far one mouse-wheel step moves the settings pages"; searchKeywords: "scroll speed wheel fast" }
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
                model: be.data ? be.data.overlays : []
                delegate: SettingsRow {
                    required property var modelData
                    readonly property var parts: String(modelData).trim().split(/\s+/)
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
