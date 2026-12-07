import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// island activities: Settings > Island > Live activities. look.island_timer / _rec / _calls / _downloads / _games and
// the Pomodoro lengths in ~/.config/serp-settings/hypr.ini; the timer is started through ~/.local/bin/serp-island.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/serp-island"
    readonly property bool islandOn: String(be.hv("look.island_style", "off")) !== "off"
    property var st: ({ timer: "", left: 0, paused: false, round: 1, activities: [] })

    function fmt(s) { let m = Math.floor(s / 60), x = s % 60; return m + ":" + (x < 10 ? "0" : "") + x; }
    function run(args) { Quickshell.execDetached([tab.tool].concat(args)); poll.restart(); }

    // what the island is doing now
    Process {
        id: statusProc
        command: [tab.tool, "status"]
        stdout: StdioCollector { onStreamFinished: { try { tab.st = JSON.parse(text); } catch (e) {} } }
    }
    Timer { id: poll; interval: 1000; repeat: true; triggeredOnStart: true; running: tab.visible; onTriggered: statusProc.running = true }

    // a pretend island cycling through what it can show
    component Demo: Rectangle {
        id: demo
        property int i: 0
        readonly property var items: [
            { icon: "󰔟", title: "Focus 1/4", sub: "24:12", tone: ThemeBackend.mauve, p: 0.2 },
            { icon: "󰻃", title: "Recording", sub: "0:42", tone: ThemeBackend.red, p: -1 },
            { icon: "󰏲", title: "Discord call", sub: "12:03", tone: ThemeBackend.green, p: -1 },
            { icon: "󰇚", title: "photos.zip", sub: "84.1 MB", tone: ThemeBackend.mauve, p: -1 },
            { icon: "󰊗", title: "Playing a game", sub: "1:04:10", tone: ThemeBackend.mauve, p: -1 }
        ]
        readonly property var it: items[i % items.length]
        Timer { interval: 2200; repeat: true; running: tab.visible; onTriggered: demo.i++ }
        width: dRow.implicitWidth + tab.rootObj.s(36); height: tab.rootObj.s(38); radius: height / 2
        Behavior on width { SpringAnimation { spring: 3; damping: 0.3 } }
        color: Qt.alpha(ThemeBackend.crust, 0.96)
        border.width: 1; border.color: Qt.alpha(demo.it.tone, 0.7)
        Behavior on border.color { ColorAnimation { duration: 300 } }
        Row {
            id: dRow
            anchors.centerIn: parent
            spacing: tab.rootObj.s(8)
            Text { text: demo.it.icon; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: tab.rootObj.s(15); color: demo.it.tone; anchors.verticalCenter: parent.verticalCenter }
            Text { text: demo.it.title; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: tab.rootObj.s(12); font.weight: Font.Bold; color: ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
            Text { text: demo.it.sub; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: tab.rootObj.s(12); font.weight: Font.Black; color: demo.it.tone; anchors.verticalCenter: parent.verticalCenter }
        }
        Rectangle {
            visible: demo.it.p >= 0
            anchors.bottom: parent.bottom; anchors.bottomMargin: 3
            x: parent.radius * 0.6; height: 2; radius: 1; color: demo.it.tone
            width: (parent.width - parent.radius * 1.2) * Math.max(0, demo.it.p)
        }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󱫠"
            title: "Live activities"
            subtitle: "Things that last stay on the island while they run, with their controls one hover away: a timer or Pomodoro, a screen recording or share, a call, a download, the game you are playing."
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: tab.rootObj.s(96)
            radius: tab.rootObj.s(14)
            color: Qt.alpha(ThemeBackend.crust, 0.6)
            border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.25)
            Demo { anchors.horizontalCenter: parent.horizontalCenter; y: tab.rootObj.s(16) }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: tab.rootObj.s(10)
                text: tab.islandOn ? "Hover the island for each activity's buttons" : "The island is off: pick a style under Island > Look to see these"
                font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12)
                color: tab.islandOn ? ThemeBackend.subtext0 : ThemeBackend.peach
            }
        }

        XSection { rootObj: tab.rootObj; text: "Timer" }
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_island_timer_now"
                icon: tab.st.timer === "" ? "󰔛" : (tab.st.paused ? "󰏤" : "󰔟")
                title: tab.st.timer === "" ? "No timer running" : (tab.st.timer === "timer" ? "Timer" : tab.st.timer === "focus" ? "Focus, round " + tab.st.round : tab.st.timer === "break" ? "Break" : "Long break") + (tab.st.timer !== "" ? " · " + tab.fmt(tab.st.left) + (tab.st.paused ? " (paused)" : " left") : "")
                description: tab.st.timer === "" ? "Start one here, or from a key with serp-island timer 25" : "It counts down on the island; hover it to pause, add a minute or stop"
                searchKeywords: "timer countdown island status"
                RowLayout {
                    spacing: tab.rootObj.s(8)
                    visible: tab.st.timer !== ""
                    XActionButton { rootObj: tab.rootObj; label: tab.st.paused ? "Resume" : "Pause"; onClicked: tab.run(["toggle"]) }
                    XActionButton { rootObj: tab.rootObj; label: "Stop"; onClicked: tab.run(["stop"]) }
                }
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_island_timer_start"
                icon: "󰔛"; title: "Start a timer"
                description: "Counts down on the island and chimes when it ends"
                searchKeywords: "timer start minutes countdown"
                RowLayout {
                    spacing: tab.rootObj.s(6)
                    Repeater {
                        model: [1, 5, 10, 15, 25, 60]
                        delegate: XActionButton { required property int modelData; rootObj: tab.rootObj; label: modelData === 60 ? "1 h" : modelData + " min"; onClicked: tab.run(["timer", String(modelData)]) }
                    }
                }
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_island_pomodoro"
                icon: "󰔟"; title: "Pomodoro"
                description: "Focus, short break, focus ... and a long break after the last round. Each change shows on the island"
                searchKeywords: "pomodoro focus break timer"
                RowLayout {
                    spacing: tab.rootObj.s(8)
                    XActionButton { rootObj: tab.rootObj; label: "Start"; onClicked: tab.run(["pomodoro"]) }
                    XActionButton { rootObj: tab.rootObj; label: "Skip"; visible: tab.st.timer !== "" && tab.st.timer !== "timer"; onClicked: tab.run(["skip"]) }
                }
            }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_timer_sound"; fallback: true; icon: "󰂞"; title: "Chime"; description: "A short sound when a timer or Pomodoro phase ends"; searchKeywords: "timer sound chime alarm" }
        }

        XSection { rootObj: tab.rootObj; text: "Deep focus" }
        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.focus_key"; fallback: true; icon: "󰽥"; title: "Super + O starts a session"; description: "Do Not Disturb comes on and the windows you are not using dim. Press it again to end early; both are put back"; searchKeywords: "deep focus zen do not disturb dim session super o" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.island_deep_min"; fallback: 50; icon: "󰔛"; title: "Session length"; description: "Minutes. Works with the island hidden; it tells you with a notification when it ends"; labels: ["25", "50", "90"]; values: [25, 50, 90]; searchKeywords: "deep focus length minutes" }
        }

        XSection { rootObj: tab.rootObj; text: "Pomodoro lengths" }
        SettingsBlob {
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.island_pomo_focus"; fallback: 25; icon: "󰔟"; title: "Focus"; description: "Minutes of work per round"; labels: ["15", "25", "45", "50"]; values: [15, 25, 45, 50]; searchKeywords: "pomodoro focus length" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.island_pomo_break"; fallback: 5; icon: "󰅶"; title: "Short break"; description: "Minutes between rounds"; labels: ["5", "10", "15"]; values: [5, 10, 15]; searchKeywords: "pomodoro break length" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.island_pomo_long"; fallback: 15; icon: "󰒲"; title: "Long break"; description: "Minutes after the last round"; labels: ["15", "20", "30"]; values: [15, 20, 30]; searchKeywords: "pomodoro long break" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.island_pomo_rounds"; fallback: 4; icon: "󰑖"; title: "Rounds"; description: "Focus rounds before the long break"; labels: ["2", "3", "4", "6"]; values: [2, 3, 4, 6]; searchKeywords: "pomodoro rounds" }
        }

        XSection { rootObj: tab.rootObj; text: "What stays on the island" }
        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_timer"; fallback: true; icon: "󰔛"; title: "Timer and Pomodoro"; description: "The time left, with pause, +1 minute, skip and stop"; searchKeywords: "island timer pomodoro" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_rec"; fallback: true; icon: "󰻃"; title: "Recording and screen sharing"; description: "A red dot and the time while a screen recorder runs or an app shares your screen; stop a recording (or save a replay clip) from the island"; searchKeywords: "island recording screen share gpu-screen-recorder" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_calls"; fallback: true; icon: "󰏲"; title: "Calls and the microphone"; description: "Discord, Teams, Zoom and other calls (or any app using your mic), how long, and a button to mute your mic"; searchKeywords: "island call discord microphone mic" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_downloads"; fallback: true; icon: "󰇚"; title: "Downloads"; description: "Files arriving in Downloads with their size and speed, then a Downloaded note with Open and Folder"; searchKeywords: "island downloads progress" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_games"; fallback: true; icon: "󰊗"; title: "Games"; description: "The Steam game you are playing and for how long"; searchKeywords: "island games steam playing" }
        }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6); Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            lineHeight: 1.3
            text: "The most important activity shows while the island is small, with +N when there are more. A timer keeps going through a shell reload. For a key, bind a command such as serp-island timer 25, serp-island pomodoro or serp-island toggle."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: ThemeBackend.subtext0
        }
    }
}
