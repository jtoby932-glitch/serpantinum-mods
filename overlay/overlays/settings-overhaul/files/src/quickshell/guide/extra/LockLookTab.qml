import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// lock-orbit: Settings > Display > Lock screen look. Options are look.lock_* in ~/.config/serp-settings/hypr.ini,
// read by lock/LockContent.qml and lock/OrbitLock.qml. Unlocking itself (password, fingerprint, attempt limits)
// is unchanged and stays on the Lock screen page.
GuideTab {
    id: tab
    SerpBackend { id: be }

    readonly property string styleNow: String(be.hv("look.lock_style", "orbit"))
    readonly property bool orbit: tab.styleNow !== "classic"
    readonly property var known: ["orbit", "classic", "vault", "shatter", "tide", "expressive", "signal", "nebula"]
    readonly property string shellQml: Quickshell.env("HOME") + "/.local/share/serpantinum/current/src/quickshell/Shell.qml"

    component StyleCard: Rectangle {
        id: sc
        property string kind: "orbit"
        property string title: ""
        property string description: ""
        property string glyph: ""
        readonly property bool selected: tab.styleNow === sc.kind || (sc.kind === "orbit" && tab.known.indexOf(tab.styleNow) < 0)
        implicitHeight: scCol.implicitHeight + tab.rootObj.s(24)
        radius: Math.min(ThemeBackend.borderRadius + tab.rootObj.s(4), tab.rootObj.s(18))
        color: scHover.hovered ? Qt.alpha(ThemeBackend.surface1, 0.6) : Qt.alpha(ThemeBackend.surface0, 0.55)
        border.width: sc.selected ? Math.max(2, tab.rootObj.s(2)) : 1
        border.color: sc.selected ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, scHover.hovered ? 0.35 : 0.1)
        Behavior on color { ColorAnimation { duration: 160 } }
        ColumnLayout {
            id: scCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: tab.rootObj.s(12)
            spacing: tab.rootObj.s(10)
            Rectangle {
                id: mini
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(width * 9 / 16)
                radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(10))
                clip: true
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(ThemeBackend.mauve, 0.18) }
                    GradientStop { position: 1; color: Qt.alpha(ThemeBackend.crust, 0.9) }
                }
                // orbit sketch: stacked clock left, ring with beads right
                Item {
                    anchors.fill: parent
                    visible: sc.kind === "orbit"
                    Rectangle { x: mini.width * 0.08; y: mini.height * 0.2; width: mini.width * 0.16; height: mini.height * 0.2; radius: 3; color: ThemeBackend.mauve }
                    Rectangle { x: mini.width * 0.08; y: mini.height * 0.44; width: mini.width * 0.16; height: mini.height * 0.2; radius: 3; color: Qt.alpha(ThemeBackend.text, 0.55) }
                    Rectangle { x: mini.width * 0.08; y: mini.height * 0.7; width: mini.width * 0.24; height: mini.height * 0.05; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.35) }
                    Rectangle {
                        id: ringS
                        width: mini.height * 0.46; height: width; radius: width / 2
                        x: mini.width * 0.68 - width / 2; y: mini.height * 0.42 - height / 2
                        color: Qt.alpha(ThemeBackend.surface0, 0.9)
                        border.width: Math.max(1, tab.rootObj.s(2)); border.color: ThemeBackend.mauve
                        Repeater {
                            model: 6
                            delegate: Rectangle {
                                required property int index
                                readonly property real a: -Math.PI / 2 + index * Math.PI / 8 + (scHover.hovered ? spin.v : 0)
                                width: tab.rootObj.s(6); height: width; radius: width / 2
                                x: ringS.width / 2 + Math.cos(a) * ringS.width / 2 - width / 2
                                y: ringS.height / 2 + Math.sin(a) * ringS.height / 2 - height / 2
                                color: ThemeBackend.mauve
                            }
                        }
                    }
                    Rectangle { x: mini.width * 0.6; y: mini.height * 0.72; width: mini.width * 0.16; height: mini.height * 0.04; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.4) }
                    Rectangle { x: mini.width * 0.08; y: mini.height * 0.84; width: mini.width * 0.2; height: mini.height * 0.08; radius: 3; color: Qt.alpha(ThemeBackend.base, 0.8); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.4) }
                    Rectangle { x: mini.width * 0.8; y: mini.height * 0.85; width: mini.width * 0.12; height: mini.height * 0.07; radius: height / 2; color: Qt.alpha(ThemeBackend.base, 0.8) }
                }
                // the animated styles: their glyph, turning slowly on hover
                Text {
                    anchors.centerIn: parent
                    visible: sc.glyph !== ""
                    text: sc.glyph
                    font.family: "Symbols Nerd Font"; font.pixelSize: mini.height * 0.42
                    color: ThemeBackend.mauve
                    rotation: scHover.hovered ? spin.v * 57.3 * 0.25 : 0
                }
                // classic sketch: thin clock top left
                Item {
                    anchors.fill: parent
                    visible: sc.kind === "classic"
                    Rectangle { x: mini.width * 0.1; y: mini.height * 0.12; width: mini.width * 0.24; height: mini.height * 0.36; radius: 3; color: "transparent"; border.width: 1; border.color: Qt.alpha(ThemeBackend.text, 0.5) }
                    Rectangle { x: mini.width * 0.38; y: mini.height * 0.46; width: mini.width * 0.24; height: mini.height * 0.12; radius: height / 2; color: Qt.alpha(ThemeBackend.base, 0.8); border.width: 1; border.color: Qt.alpha(ThemeBackend.text, 0.2) }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: sc.title; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(14); font.weight: Font.Bold; color: sc.selected ? ThemeBackend.mauve : ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Text { visible: sc.selected; text: "󰄬"; font.family: "Symbols Nerd Font"; font.pixelSize: tab.rootObj.s(14); color: ThemeBackend.mauve }
            }
            Text { Layout.fillWidth: true; text: sc.description; wrapMode: Text.WordWrap; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); color: ThemeBackend.subtext0 }
        }
        HoverHandler { id: scHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: if (!sc.selected) be.set("look.lock_style", sc.kind) }
    }
    QtObject { id: spin; property real v: 0 }
    NumberAnimation { target: spin; property: "v"; from: 0; to: Math.PI * 2; duration: 6000; loops: Animation.Infinite; running: true }

    component ActionButton: Rectangle {
        id: ab
        property string label: ""
        property bool primary: true
        signal clicked()
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        implicitWidth: abTxt.implicitWidth + tab.rootObj.s(28)
        implicitHeight: tab.rootObj.s(34)
        radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(10))
        color: ab.primary ? (abMouse.containsMouse ? Qt.lighter(ThemeBackend.mauve, 1.1) : ThemeBackend.mauve) : (abMouse.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.2) : Qt.alpha(ThemeBackend.text, 0.08))
        Text { id: abTxt; anchors.centerIn: parent; text: ab.label; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); font.weight: Font.Bold; color: ab.primary ? ThemeBackend.crust : ThemeBackend.text }
        MouseArea { id: abMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ab.clicked() }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰌾"
            title: "Lock screen"
            subtitle: "How the lock screen (Super+L) looks. Unlocking itself (password, fingerprint, attempt limits) is on the Lock screen page and is unchanged."
        }

        XSection { rootObj: tab.rootObj; text: "Style" }
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: tab.rootObj.s(8)
            rowSpacing: tab.rootObj.s(8)
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "orbit"; title: "Orbit"
                description: "A big clock, your picture inside a ring, and each character you type lands on the ring. Music, weather and power buttons along the bottom"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "vault"; title: "Vault"; glyph: "󱉼"
                description: "A safe door: rings for the hours and minutes, every key turns the dial and lights a bolt. Unlocking pulls the bolts back, spins the handle and swings the door open"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "shatter"; title: "Shatter"; glyph: "󰠤"
                description: "Frosted glass with the time etched in. Every key cracks it a little more; a wrong password heals the cracks. Unlocking smashes the pane into falling shards"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "tide"; title: "Tide"; glyph: "󰼮"
                description: "Your wallpaper and clock under moving water. Keys drop ripples that bend the clock; the water floods in when you lock and drains away when you unlock"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "expressive"; title: "Expressive"; glyph: "󰠱"
                description: "A huge rolling-digit clock over a breathing blob, cards for you, the music and the week. Every key pops a new shape into the password pill"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "signal"; title: "Signal"; glyph: "󰟴"
                description: "A phosphor terminal on an old CRT. ACCESS DENIED glitches the picture; ACCESS GRANTED switches the tube off to a dot"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "nebula"; title: "Nebula"; glyph: "󰙴"
                description: "The time drawn in drifting stardust over a nebula made from your wallpaper. Your password draws a constellation; unlocking jumps to warp"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "classic"; title: "Classic"
                description: "Serpantinum's original lock screen with its intro animations and system dashboard"
            }
        }
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_lock_preview"
                icon: "󰈈"
                title: "Preview"
                description: "Shows the lock screen without locking. Any password works, type \"wrong\" to see a failed attempt, Esc closes"
                searchKeywords: "lock screen preview test"
                RowLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: tab.rootObj.s(8)
                    ActionButton { label: "Lock now"; primary: false; onClicked: Quickshell.execDetached(["serpantinum", "lock"]) }
                    ActionButton { label: "Preview"; onClicked: Quickshell.execDetached(["quickshell", "-p", tab.shellQml, "ipc", "call", "lockpreview", "open", ""]) }
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Orbit" }
        Text {
            visible: !tab.orbit
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: "These apply to the Orbit style."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: ThemeBackend.subtext0
        }
        SettingsBlob {
            opacity: tab.orbit ? 1 : 0.55
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.lock_clock"; fallback: "stacked"; labels: ["Stacked", "One line"]; values: ["stacked", "inline"]; controlWidth: tab.rootObj.s(240); icon: "󰥔"; title: "Clock"; description: "Hours above minutes, or on one line"; searchKeywords: "lock clock stacked inline" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.lock_blur"; fallback: "strong"; labels: ["Off", "Light", "Strong"]; values: ["off", "light", "strong"]; controlWidth: tab.rootObj.s(280); icon: "󰂵"; title: "Wallpaper blur"; description: "How blurred your wallpaper is behind the lock"; searchKeywords: "lock blur wallpaper background" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.lock_seconds"; fallback: true; icon: "󰔟"; title: "Seconds dot"; description: "A dot that goes round the ring once a minute"; searchKeywords: "lock seconds orbit dot" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.lock_avatar"; fallback: true; icon: "󰀄"; title: "Your picture"; description: "Your account picture in the ring, otherwise your initial"; searchKeywords: "lock avatar picture face" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.lock_greeting"; fallback: true; icon: "󰙊"; title: "Greeting"; description: "Good morning, afternoon or evening under the date"; searchKeywords: "lock greeting" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.lock_media"; fallback: true; icon: "󰝚"; title: "Music controls"; description: "What's playing, with previous, play/pause and next, while locked"; searchKeywords: "lock music media controls" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.lock_weather"; fallback: true; icon: "󰖐"; title: "Weather"; description: "Current temperature next to the power buttons"; searchKeywords: "lock weather" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.lock_anim"; fallback: "full"; labels: ["Full", "Subtle", "Off"]; values: ["full", "subtle", "off"]; controlWidth: tab.rootObj.s(280); icon: "󰑮"; title: "Animations"; description: "The desktop dissolving into the lock, beads popping onto the ring, the shake on a wrong password and the unlock"; searchKeywords: "lock animation" }
        }

        XSection { rootObj: tab.rootObj; text: "If something goes wrong" }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6)
            Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            text: "If the chosen lock style ever fails to load, the classic one appears instead. If it shows but you can't type, press <b>Ctrl+Alt+F4</b>, log in, run <b>~/.local/bin/serp-settings set look.lock_style classic</b>, then press <b>Ctrl+Alt+F3</b> to go back to your desktop: the classic lock will be there."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            lineHeight: 1.3
            color: ThemeBackend.subtext0
        }
    }
}
