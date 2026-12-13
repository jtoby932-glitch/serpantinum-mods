import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// hub-looks: Settings > Launcher > Super menu. look.hub_* in ~/.config/serp-settings/hypr.ini, read by
// serp-hub (~/.config/quickshell/serp-hub/Hub.qml) only when it runs in Serpantinum: Caelestia and DarkShadow
// keep the grid. The tiles themselves come from ~/.config/serp-hub/menu.json.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property string key: "look.hub_style"

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰀻"
            title: "Super menu"
            subtitle: "The menu you get by tapping Super on its own: apps, display, wallpapers, settings, power and the rest. Pick how it looks; what's in it stays the same."
        }

        XSection { rootObj: tab.rootObj; text: "Style" }
        GridLayout {
            Layout.fillWidth: true
            columns: SerpLook.lookCols   // settings-overhaul: look.settings_cards
            columnSpacing: tab.rootObj.s(8)
            rowSpacing: tab.rootObj.s(8)

            LookCard {
                id: cGrid
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "grid"; kind: "grid"; title: "Grid"
                description: "The original: a card with the clock on top and big tiles that pop in one after another"
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.5; height: parent.height * 0.8
                    radius: tab.rootObj.s(6); color: Qt.alpha(ThemeBackend.base, 0.9); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.3)
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.08; width: parent.width * 0.3; height: parent.height * 0.08; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.6) }
                    Grid {
                        anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.26
                        columns: 4; spacing: parent.width * 0.03
                        Repeater {
                            model: 12
                            delegate: Rectangle {
                                required property int index
                                readonly property bool on: index === (cGrid.hovered ? Math.floor(cGrid.t / (Math.PI * 2) * 12) % 12 : 0)
                                width: cGrid.mini.width * 0.5 * 0.2; height: width * 0.85; radius: width * 0.2
                                color: on ? Qt.alpha(ThemeBackend.mauve, 0.4) : Qt.alpha(ThemeBackend.surface1, 0.9)
                                border.width: on ? 1 : 0; border.color: ThemeBackend.mauve
                            }
                        }
                    }
                }
            }
            LookCard {
                id: cRing
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "grid"; kind: "ring"; title: "Ring"
                description: "The items on a circle round the clock. A lit arc glides to the one you pick; opening throws them out from the middle"
                Item {
                    anchors.fill: parent
                    readonly property real cx: width / 2
                    readonly property real cy: height / 2
                    readonly property real r: height * 0.36
                    Rectangle { width: parent.r * 2; height: width; radius: width / 2; x: parent.cx - width / 2; y: parent.cy - height / 2; color: "transparent"; border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.35) }
                    Rectangle { width: parent.r * 0.9; height: width; radius: width / 2; x: parent.cx - width / 2; y: parent.cy - height / 2; color: Qt.alpha(ThemeBackend.base, 0.95); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.6)
                        Rectangle { anchors.centerIn: parent; width: parent.width * 0.5; height: parent.height * 0.14; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.6) } }
                    Repeater {
                        model: 12
                        delegate: Rectangle {
                            required property int index
                            readonly property real a: (-90 + index * 30) * Math.PI / 180
                            readonly property bool on: index === (cRing.hovered ? Math.floor(cRing.t / (Math.PI * 2) * 12) % 12 : 0)
                            width: parent.r * (on ? 0.36 : 0.28); height: width; radius: width / 2
                            x: parent.cx + Math.cos(a) * parent.r - width / 2
                            y: parent.cy + Math.sin(a) * parent.r - height / 2
                            color: on ? Qt.alpha(ThemeBackend.mauve, 0.45) : Qt.alpha(ThemeBackend.surface1, 0.95)
                            border.width: 1; border.color: on ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, 0.25)
                        }
                    }
                }
            }
            LookCard {
                id: cStrip
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "grid"; kind: "strip"; title: "Strip"
                description: "A big, thin clock over one glass shelf of icons. The one you pick rises and swells with its name above it"
                Item {
                    anchors.fill: parent
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.18; width: parent.width * 0.34; height: parent.height * 0.17; radius: 3; color: Qt.alpha(ThemeBackend.text, 0.5) }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.39; width: parent.width * 0.22; height: parent.height * 0.04; radius: 2; color: Qt.alpha(ThemeBackend.mauve, 0.8) }
                    Rectangle {
                        id: shelfMini
                        anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.58
                        width: parent.width * 0.84; height: parent.height * 0.2; radius: height * 0.3
                        color: Qt.alpha(ThemeBackend.base, 0.9); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.3)
                    }
                    Repeater {
                        model: 9
                        delegate: Rectangle {
                            required property int index
                            readonly property int sel: cStrip.hovered ? Math.floor(cStrip.t / (Math.PI * 2) * 9) % 9 : 2
                            readonly property bool on: index === sel
                            width: shelfMini.width / 9 * 0.78 * (on ? 1.2 : 1); height: width; radius: width * 0.25
                            x: shelfMini.x + shelfMini.width / 9 * (index + 0.5) - width / 2
                            y: shelfMini.y + shelfMini.height / 2 - height / 2 - (on ? shelfMini.height * 0.35 : 0)
                            color: on ? Qt.alpha(ThemeBackend.mauve, 0.45) : Qt.alpha(ThemeBackend.surface1, 0.95)
                            border.width: on ? 1 : 0; border.color: ThemeBackend.mauve
                        }
                    }
                }
            }
            LookCard {
                id: cSide
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "grid"; kind: "sidebar"; title: "Sidebar"
                description: "A tall glass panel slides in from the left with the clock, a greeting and the items as a list"
                Rectangle {
                    x: parent.width * 0.04; y: parent.height * 0.06
                    width: parent.width * 0.3; height: parent.height * 0.88
                    radius: tab.rootObj.s(6); color: Qt.alpha(ThemeBackend.base, 0.92); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.3)
                    Rectangle { x: parent.width * 0.12; y: parent.height * 0.07; width: parent.width * 0.55; height: parent.height * 0.1; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.6) }
                    Rectangle {
                        x: parent.width * 0.06; width: parent.width * 0.88; height: parent.height * 0.075; radius: 3
                        y: parent.height * 0.26 + (cSide.hovered ? Math.floor(cSide.t / (Math.PI * 2) * 8) % 8 : 0) * parent.height * 0.085
                        color: Qt.alpha(ThemeBackend.mauve, 0.3)
                        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    }
                    Column {
                        x: parent.width * 0.12; y: parent.height * 0.275; spacing: parent.height * 0.085 - parent.height * 0.04
                        Repeater { model: 8; delegate: Rectangle { width: cSide.mini.width * 0.3 * 0.55; height: cSide.mini.height * 0.88 * 0.04; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.35) } }
                    }
                }
            }
            LookCard {
                id: cDeck
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "grid"; kind: "deck"; title: "Deck"
                description: "Big cards in a fanned deck under the clock. The chosen card stands in the middle; scroll or use the arrows to slide the deck"
                Item {
                    id: deckMini
                    anchors.fill: parent
                    readonly property real sel: cDeck.hovered ? 1 + 2 * (0.5 + 0.5 * Math.sin(cDeck.t)) : 2
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.1; width: parent.width * 0.26; height: parent.height * 0.13; radius: 3; color: Qt.alpha(ThemeBackend.text, 0.6) }
                    Repeater {
                        model: 5
                        delegate: Rectangle {
                            required property int index
                            readonly property real d: index - deckMini.sel
                            readonly property real ad: Math.abs(d)
                            width: deckMini.width * 0.17; height: deckMini.height * 0.48
                            x: deckMini.width / 2 - width / 2 + Math.sign(d) * Math.min(ad, 1) * deckMini.width * 0.15 + Math.sign(d) * Math.max(0, ad - 1) * deckMini.width * 0.1
                            y: deckMini.height * 0.34
                            z: 10 - ad
                            scale: 1 - ad * 0.12; opacity: 1 - ad * 0.25
                            radius: 5
                            color: ad < 0.5 ? Qt.tint(ThemeBackend.surface1, Qt.alpha(ThemeBackend.mauve, 0.3)) : ThemeBackend.surface0
                            border.width: 1; border.color: ad < 0.5 ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.text, 0.12)
                            transform: Rotation { origin.x: width / 2; origin.y: height / 2; axis { x: 0; y: 1; z: 0 } angle: Math.max(-35, Math.min(35, -d * 28)) }
                            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.22; width: parent.width * 0.5; height: width; radius: width / 2; color: ad < 0.5 ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, 0.2) }
                        }
                    }
                }
            }
            LookCard {
                id: cBento
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "grid"; kind: "bento"; title: "Bento"
                description: "A bento box: one big tile with the clock, the date and a greeting, beside a grid of item tiles. The chosen tile fills with the accent"
                Item {
                    anchors.fill: parent
                    readonly property real c: height * 0.22
                    readonly property real g: height * 0.035
                    readonly property real w0: 2 * c + g
                    readonly property real x0: (width - (w0 + g + 4 * c + 3 * g)) / 2
                    readonly property real y0: (height - (3 * c + 2 * g)) / 2
                    Rectangle {
                        x: parent.x0; y: parent.y0; width: parent.w0; height: 3 * parent.c + 2 * parent.g; radius: 6
                        border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.35)
                        gradient: Gradient { GradientStop { position: 0; color: Qt.tint(ThemeBackend.surface0, Qt.alpha(ThemeBackend.mauve, 0.3)) } GradientStop { position: 1; color: ThemeBackend.base } }
                        Rectangle { x: parent.width * 0.1; y: parent.height * 0.16; width: parent.width * 0.7; height: parent.height * 0.17; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.7) }
                        Rectangle { x: parent.width * 0.1; y: parent.height * 0.8; width: parent.width * 0.4; height: parent.height * 0.06; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.45) }
                    }
                    Repeater {
                        model: 12
                        delegate: Rectangle {
                            required property int index
                            readonly property int sel: cBento.hovered ? Math.floor(cBento.t / (Math.PI * 2) * 12) % 12 : 2
                            x: parent.x0 + parent.w0 + parent.g + (index % 4) * (parent.c + parent.g)
                            y: parent.y0 + Math.floor(index / 4) * (parent.c + parent.g)
                            width: parent.c; height: parent.c; radius: 5
                            color: index === sel ? ThemeBackend.mauve : ThemeBackend.surface0
                            border.width: index === sel ? 0 : 1; border.color: Qt.alpha(ThemeBackend.text, 0.1)
                            Rectangle { x: parent.width * 0.16; y: parent.height * 0.16; width: parent.width * 0.3; height: width; radius: 2; color: parent.index === parent.sel ? ThemeBackend.crust : Qt.alpha(ThemeBackend.mauve, 0.8) }
                        }
                    }
                }
            }
        }

        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_hub_try"
                icon: "󰈈"
                title: "Try it"
                description: "Opens the Super menu. Esc closes it again"
                searchKeywords: "super menu hub preview try"
                XActionButton { rootObj: tab.rootObj; label: "Open menu"; onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/serp-hub", "toggle"]) }
            }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.hub_anim"; fallback: "full"; labels: ["Full", "Calm", "Off"]; values: ["full", "calm", "off"]; controlWidth: tab.rootObj.s(280); icon: "󰑮"; title: "Animations"; description: "Tiles popping in, the ring opening, the shelf rising, the panel sliding and the deck being dealt. Calm slows them down, Off shows the menu at once"; searchKeywords: "super menu hub animation motion" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.hub_blur"; fallback: true; icon: "󰂵"; title: "Blur behind it"; description: "Frosts the desktop behind the menu while it's open"; searchKeywords: "super menu hub blur frosted background" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.nav_wasd"; fallback: true; icon: "󰌌"; title: "Move with W A S D"; description: "W A S D move like the arrow keys, E opens and Q goes back, in this menu and the display switcher. In the launcher hold Alt with them, since letters type there. Numbers 1 to 9 jump straight to an item"; searchKeywords: "wasd keys keyboard arrows navigate super menu launcher" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.switcher"; fallback: true; icon: "󰕰"; title: "Alt + Tab window switcher"; description: "Hold Alt and tap Tab to see your windows as live thumbnails, most recent first; let go to switch. A quick tap jumps to the previous window. Shift+Tab, A or the left arrow go back; Esc cancels"; searchKeywords: "alt tab window switcher switch windows thumbnails" }
        }

        XSection { rootObj: tab.rootObj; text: "What's in the menu" }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6); Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: "The items are listed in ~/.config/serp-hub/menu.json: each has a label, an icon and the command it runs. It's read every time the menu opens, so changes show straight away. If a style ever fails to load, the grid opens instead. Caelestia and DarkShadow always use the grid."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            lineHeight: 1.3
            color: ThemeBackend.subtext0
        }
    }
}
