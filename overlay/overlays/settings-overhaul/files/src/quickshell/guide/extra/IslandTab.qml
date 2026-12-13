import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// island: Settings > Island. look.island_* in ~/.config/serp-settings/hypr.ini, read by island/Island.qml.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property string key: "look.island_style"

    // the top of a pretend screen; the island in the middle grows while the card is hovered
    component Sketch: Item {
        id: sk
        property var card
        property string kind: "pill"
        anchors.fill: parent
        readonly property bool big: sk.card && sk.card.hovered && Math.sin(sk.card.t * 1.5) > -0.2
        readonly property real w: sk.kind === "orb" && !big ? height * 0.16 : (big ? width * 0.62 : width * 0.3)
        readonly property real h: big ? height * 0.3 : height * 0.16
        Rectangle {   // the window under it
            x: parent.width * 0.08; y: parent.height * 0.38; width: parent.width * 0.84; height: parent.height * 0.56
            radius: 4; color: Qt.alpha(ThemeBackend.base, 0.55); border.width: 1; border.color: Qt.alpha(ThemeBackend.text, 0.08)
        }
        // split: the bubble beside it
        Rectangle {
            visible: sk.kind === "split"
            x: (parent.width + sk.w) / 2 + 4 - sk.h * 0.6; y: parent.height * 0.06
            width: sk.h; height: sk.h; radius: height / 2
            opacity: sk.big ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
            color: Qt.alpha(ThemeBackend.crust, 0.96); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.6)
            Rectangle { anchors.centerIn: parent; width: parent.width * 0.32; height: width; radius: width / 2; color: ThemeBackend.mauve }
        }
        // halo: a rim of light running round
        Rectangle {
            id: haloRim
            visible: sk.kind === "halo"
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.06 - 1.5
            width: sk.w + 3; height: sk.h + 3; radius: height / 2
            property real p: 0
            NumberAnimation on p { from: -0.2; to: 1.2; duration: 3000; loops: Animation.Infinite; running: haloRim.visible }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(ThemeBackend.mauve, 0.25) }
                GradientStop { position: Math.max(0.001, Math.min(0.998, haloRim.p - 0.2)); color: Qt.alpha(ThemeBackend.mauve, 0.25) }
                GradientStop { position: Math.max(0.002, Math.min(0.999, haloRim.p)); color: ThemeBackend.mauve }
                GradientStop { position: Math.max(0.003, Math.min(0.9995, haloRim.p + 0.2)); color: Qt.alpha(ThemeBackend.mauve, 0.25) }
                GradientStop { position: 1; color: Qt.alpha(ThemeBackend.mauve, 0.25) }
            }
            Behavior on width { SpringAnimation { spring: 3; damping: 0.3 } }
            Behavior on height { SpringAnimation { spring: 3; damping: 0.3 } }
        }
        Rectangle {
            visible: sk.kind !== "off"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: sk.kind === "split" && !sk.big ? -sk.h * 0.6 : 0
            Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: 220 } }
            readonly property bool flush: sk.kind === "notch" || sk.kind === "drawer"
            y: flush ? 0 : parent.height * 0.06
            width: sk.w; height: sk.h
            radius: sk.kind === "drawer" ? Math.min(height / 2, 14) : sk.kind === "notch" ? Math.min(height / 2, 10) : height / 2
            topLeftRadius: flush ? 0 : height / 2
            topRightRadius: flush ? 0 : height / 2
            color: sk.kind === "drawer" ? ThemeBackend.base : Qt.alpha(ThemeBackend.crust, 0.96)
            border.width: (flush || sk.kind === "halo") ? 0 : 1
            border.color: Qt.alpha(ThemeBackend.mauve, sk.big ? 0.8 : 0.35)
            Behavior on width { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] } }
            Behavior on height { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] } }
            Rectangle { visible: sk.kind === "notch"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width * 0.7; height: 1.5; color: ThemeBackend.mauve }
            Row {
                anchors.centerIn: parent
                spacing: 4
                visible: sk.big
                Rectangle { width: sk.h * 0.6; height: width; radius: 4; color: Qt.alpha(ThemeBackend.mauve, 0.5) }
                Column { anchors.verticalCenter: parent.verticalCenter; spacing: 3
                    Rectangle { width: sk.w * 0.45; height: 3; radius: 1.5; color: Qt.alpha(ThemeBackend.text, 0.7) }
                    Rectangle { width: sk.w * 0.3; height: 3; radius: 1.5; color: Qt.alpha(ThemeBackend.text, 0.35) } }
            }
            Rectangle { visible: !sk.big; anchors.centerIn: parent; width: sk.kind === "orb" ? sk.h * 0.35 : sk.w * 0.5; height: sk.kind === "orb" ? width : 3; radius: height / 2; color: Qt.alpha(ThemeBackend.mauve, 0.7) }
        }
        Text { visible: sk.kind === "off"; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.1; text: "nothing at the top"; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(11); color: ThemeBackend.subtext0 }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰍹"
            title: "Island"
            subtitle: "A small live shape at the top of the screen. It grows to show a notification, a new song, the volume or a workspace change, then shrinks back; timers, recordings, calls, downloads and games stay on it while they last (Live activities). Hover it for the controls."
        }

        XSection { rootObj: tab.rootObj; text: "Style" }
        GridLayout {
            Layout.fillWidth: true
            columns: SerpLook.lookCols   // settings-overhaul: look.settings_cards
            columnSpacing: tab.rootObj.s(8)
            rowSpacing: tab.rootObj.s(8)
            LookCard {
                id: c0
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "off"; kind: "off"; title: "Off"
                description: "No island. Notifications and the volume show the usual way"
                Sketch { card: c0; kind: "off" }
            }
            LookCard {
                id: c1
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "off"; kind: "pill"; title: "Pill"
                description: "A dark capsule floating under the top edge with the workspace, time and date; it glows while it shows something"
                Sketch { card: c1; kind: "pill" }
            }
            LookCard {
                id: c2
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "off"; kind: "notch"; title: "Notch"
                description: "Hangs from the top edge with curved shoulders and a lit lower edge, like a notch that opens up"
                Sketch { card: c2; kind: "notch" }
            }
            LookCard {
                id: c3
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "off"; kind: "orb"; title: "Orb"
                description: "A small circle with the workspace or music bars that bursts into a capsule, with a ring pulsing out on each event"
                Sketch { card: c3; kind: "orb" }
            }
            LookCard {
                id: c4
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "off"; kind: "halo"; title: "Halo"
                description: "A glass capsule with a band of light running round its rim and a soft glow that never quite goes out"
                Sketch { card: c4; kind: "halo" }
            }
            LookCard {
                id: c5
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "off"; kind: "split"; title: "Split"
                description: "A capsule with a small bubble beside it: the workspace, or a running timer or recording with its progress ring"
                Sketch { card: c5; kind: "split" }
            }
            LookCard {
                id: c6
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "off"; kind: "drawer"; title: "Drawer"
                description: "A solid panel that slides down out of the top edge with wide soft shoulders and rounded corners, in the style of Caelestia"
                Sketch { card: c6; kind: "drawer" }
            }
        }

        SettingsBlob {
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.island_surface"; fallback: "auto"
                labels: ["Auto", "Solid", "Tinted", "Glass", "Clear"]; values: ["auto", "solid", "tinted", "glass", "clear"]
                controlWidth: tab.rootObj.s(420)
                icon: "󰂵"; title: "Background"
                description: "Auto: each style's own. Solid: fully opaque. Tinted: dark with a hint of your accent. Glass: see-through and frosted. Clear: mostly see-through, frosted"
                searchKeywords: "island background opaque solid glass clear transparent blur tinted"
            }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.island_motion"; fallback: "smooth"
                labels: ["Smooth", "Springy"]; values: ["smooth", "spring"]
                icon: "󰑓"; title: "Motion"
                description: "Smooth glides open and closed on an eased curve; Springy is the old bouncy spring"
                searchKeywords: "island motion animation smooth spring bounce"
            }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.island_speed"; fallback: "quick"
                labels: ["Snappy", "Quick", "Relaxed"]; values: ["snappy", "quick", "relaxed"]
                controlWidth: tab.rootObj.s(330)
                icon: "󰓅"; title: "Opening speed"
                description: "How soon the dashboard opens when you rest the pointer on the island, and how fast it grows. Relaxed is the slower, earlier timing"
                searchKeywords: "island speed fast quick snappy relaxed slow responsive delay"
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_island_try"
                icon: "󰈈"
                title: "Try it"
                description: "Sends a test notification so you can see the island open"
                searchKeywords: "island test preview notification"
                XActionButton { rootObj: tab.rootObj; label: "Send test"; onClicked: Quickshell.execDetached(["notify-send", "-a", "Island", "Hello from the island", "This is how a notification looks up here."]) }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Dashboard" }
        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_dash"; fallback: true; icon: "󰕮"; title: "Open a dashboard on hover"; description: "Rest the pointer on the island and it opens into a grid of tiles, like Caelestia's dashboard. Off: hovering shows the small music controls or the date, as before"; searchKeywords: "island dashboard hover tiles caelestia" }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.island_dash_cols"; fallback: 4
                labels: ["3", "4", "5", "6"]; values: [3, 4, 5, 6]; controlWidth: tab.rootObj.s(240)
                icon: "󰕰"; title: "Columns"; description: "How many cells across. Fewer makes it squarer and taller, more makes it wider"
                searchKeywords: "island dashboard columns grid width"
            }
            XChoiceRow {
                rootObj: tab.rootObj; be: be; key: "look.island_dash_cell"; fallback: "normal"
                labels: ["Compact", "Normal", "Large"]; values: ["compact", "normal", "large"]; controlWidth: tab.rootObj.s(300)
                icon: "󰩨"; title: "Tile size"; description: "How big one cell is; the text and icons grow with it"
                searchKeywords: "island dashboard tile cell size big"
            }
        }
        IslandDashEditor { rootObj: tab.rootObj; be: be }

        XSection { rootObj: tab.rootObj; text: "What it shows" }
        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_notifs"; fallback: true; icon: "󰂚"; title: "Notifications"; description: "The app, title and first line of each new notification (not during Do Not Disturb)"; searchKeywords: "island notifications" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_music"; fallback: true; icon: "󰝚"; title: "New songs"; description: "The cover, title and artist when the track changes"; searchKeywords: "island music song track" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_volume"; fallback: true; icon: "󰕾"; title: "Volume"; description: "A level bar while the volume changes"; searchKeywords: "island volume" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.island_workspaces"; fallback: true; icon: "󰕰"; title: "Workspaces"; description: "The number of the workspace you switch to"; searchKeywords: "island workspaces" }
        }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6); Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            lineHeight: 1.3
            text: "Click the island to open the music panel (or the calendar when nothing plays); right click sends it back to small. It sits under full-screen windows."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: ThemeBackend.subtext0
        }
    }
}
