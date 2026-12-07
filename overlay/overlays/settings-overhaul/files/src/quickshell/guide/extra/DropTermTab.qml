import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// dropterm: Settings > Desktop > Drop-down terminal. look.dropterm_* in ~/.config/serp-settings/hypr.ini;
// the key is bound in serpantinum-user.lua, ~/.local/bin/serp-dropterm shows and hides the terminal.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/serp-dropterm"
    readonly property var keyNames: ({ super_grave: "Super + `", f12: "F12", super_t: "Super + T", super_z: "Super + Z" })
    readonly property bool on: be.hv("look.dropterm", true) !== false

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰆍"
            title: "Drop-down terminal"
            subtitle: "One key slides a terminal down over whatever you are doing and slides it away again. It keeps running while hidden, so what you typed is still there next time."
        }

        // a pretend screen showing where it lands, at its size
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: tab.rootObj.s(210)
            radius: tab.rootObj.s(14)
            color: Qt.alpha(ThemeBackend.crust, 0.6)
            border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.25)
            clip: true
            Item {
                id: scr
                anchors.fill: parent; anchors.margins: tab.rootObj.s(14)
                readonly property real hPct: Number(be.hv("look.dropterm_height", 50)) / 100
                readonly property real wPct: Number(be.hv("look.dropterm_width", 80)) / 100
                readonly property string pos: String(be.hv("look.dropterm_pos", "top"))
                // the desktop behind
                Repeater {
                    model: 2
                    delegate: Rectangle {
                        required property int index
                        x: index === 0 ? 0 : scr.width * 0.52; y: scr.height * 0.12
                        width: scr.width * 0.48; height: scr.height * 0.84; radius: 6
                        color: Qt.alpha(ThemeBackend.base, 0.7); border.width: 1; border.color: Qt.alpha(ThemeBackend.text, 0.06)
                        opacity: be.hv("look.dropterm_dim", true) === false ? 1 : 0.55
                    }
                }
                Rectangle {
                    id: term
                    width: scr.width * scr.wPct; height: scr.height * scr.hPct
                    x: (scr.width - width) / 2
                    property real restY: scr.pos === "bottom" ? scr.height - height : scr.pos === "centre" ? (scr.height - height) / 2 : 0
                    property bool shown: true
                    y: shown ? restY : (scr.pos === "bottom" ? scr.height + 10 : -height - 10)
                    opacity: be.hv("look.dropterm_motion", "slide") === "fade" ? (shown ? 1 : 0) : 1
                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: be.hv("look.dropterm_motion", "slide") === "slide"; NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                    radius: 8
                    color: Qt.alpha(ThemeBackend.crust, Number(be.hv("look.dropterm_opacity", 0.92)))
                    border.width: 1.5; border.color: ThemeBackend.mauve
                    Column {
                        x: 10; y: 8; spacing: 5
                        Row { spacing: 5
                            Text { text: "❯"; color: ThemeBackend.mauve; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: tab.rootObj.s(11); font.bold: true }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: term.width * 0.3; height: 3; radius: 1.5; color: Qt.alpha(ThemeBackend.text, 0.7) } }
                        Rectangle { width: term.width * 0.55; height: 3; radius: 1.5; color: Qt.alpha(ThemeBackend.text, 0.35) }
                        Rectangle { width: term.width * 0.4; height: 3; radius: 1.5; color: Qt.alpha(ThemeBackend.text, 0.35) }
                    }
                    Timer { interval: 2600; running: tab.visible && tab.on; repeat: true; onTriggered: term.shown = !term.shown }
                }
                Text {
                    anchors.right: parent.right; anchors.bottom: parent.bottom
                    text: tab.on ? (tab.keyNames[be.hv("look.dropterm_key", "super_grave")] || "Super + `") : "off"
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: tab.rootObj.s(12); font.weight: Font.Black
                    color: ThemeBackend.mauve
                }
            }
        }

        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.dropterm"; fallback: true; icon: "󰆍"; title: "Drop-down terminal"; description: "Turn the key on or off. Off also closes a running one"; searchKeywords: "dropdown drop down quake terminal scratchpad" }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.dropterm_key"; fallback: "super_grave"
                icon: "󰌌"; title: "Key"; description: "Press it to show the terminal, press again to hide it"
                labels: ["Super + `", "F12", "Super + T", "Super + Z"]; values: ["super_grave", "f12", "super_t", "super_z"]
                searchKeywords: "dropdown terminal key shortcut"
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_dropterm_try"
                icon: "󰈈"; title: "Try it"
                description: "Shows the terminal now; the key or the button hides it again"
                searchKeywords: "dropdown terminal open test"
                RowLayout {
                    spacing: tab.rootObj.s(8)
                    XActionButton { rootObj: tab.rootObj; label: "Open it"; onClicked: Quickshell.execDetached([tab.tool, "show"]) }
                    XActionButton { rootObj: tab.rootObj; label: "Start fresh"; onClicked: Quickshell.execDetached([tab.tool, "restart"]) }
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Size and place" }
        SettingsBlob {
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.dropterm_pos"; fallback: "top"
                icon: "󰁝"; title: "Comes from"; description: "Top slides down; bottom slides up; centre floats in the middle"
                labels: ["Top", "Centre", "Bottom"]; values: ["top", "centre", "bottom"]
                searchKeywords: "dropdown terminal position top bottom centre"
            }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.dropterm_height"; fallback: 50
                icon: "󰡏"; title: "Height"; description: "Share of the screen it covers, top to bottom"
                labels: ["30%", "40%", "50%", "60%", "75%", "90%"]; values: [30, 40, 50, 60, 75, 90]
                controlWidth: tab.rootObj.s(360)
                searchKeywords: "dropdown terminal height size"
            }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.dropterm_width"; fallback: 80
                icon: "󰡎"; title: "Width"; description: "Share of the screen it covers, side to side"
                labels: ["50%", "60%", "70%", "80%", "90%", "Full"]; values: [50, 60, 70, 80, 90, 100]
                controlWidth: tab.rootObj.s(360)
                searchKeywords: "dropdown terminal width size"
            }
        }

        XSection { rootObj: tab.rootObj; text: "Look and behaviour" }
        SettingsBlob {
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.dropterm_motion"; fallback: "slide"
                icon: "󰑮"; title: "Motion"; description: "How it comes and goes"
                labels: ["Slide", "Fade", "Instant"]; values: ["slide", "fade", "off"]
                searchKeywords: "dropdown terminal animation slide fade"
            }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.dropterm_opacity"; fallback: 0.92
                icon: "󰂵"; title: "See-through"; description: "How much of the desktop shows through it (starts a fresh terminal)"
                labels: ["Solid", "A little", "Some", "More"]; values: [1.0, 0.92, 0.85, 0.75]
                searchKeywords: "dropdown terminal opacity transparent"
            }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.dropterm_dim"; fallback: true; icon: "󰃝"; title: "Darken behind it"; description: "Dims the windows underneath while it shows"; searchKeywords: "dropdown terminal dim darken" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.dropterm_autohide"; fallback: false; icon: "󰘕"; title: "Hide when you click away"; description: "Clicking another window hides it and gives that window the focus"; searchKeywords: "dropdown terminal hide focus click away" }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.dropterm_app"; fallback: "kitty"
                icon: "󰞷"; title: "Terminal"; description: "Which terminal app it runs (starts a fresh terminal)"
                labels: ["kitty", "Alacritty"]; values: ["kitty", "alacritty"]
                searchKeywords: "dropdown terminal app kitty alacritty"
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6); Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            lineHeight: 1.3
            text: "Typing exit closes it; the next press starts a new one. It opens on the screen you are using and keeps clear of the bar, and of the island when it sits at the top."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: ThemeBackend.subtext0
        }
    }
}
