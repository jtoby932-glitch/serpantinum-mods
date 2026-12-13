import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// bar-styles: Settings > Bar > Look. look.bar_style / look.bar_ws in ~/.config/serp-settings/hypr.ini, read by
// bar/Bar.qml, which draws the chosen design from bar/looks/. Classic is the original modular bar.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property string key: "look.bar_style"
    readonly property bool side: SurfaceRegistry.isSideBar

    // a pretend screen with the bar along its edge; the sketch goes in `content`
    component Screen: Item {
        id: scr
        property var card
        default property alias content: strip.data
        anchors.fill: parent
        readonly property real th: Math.round(height * 0.12)
        Item {
            id: strip
            width: tab.side ? scr.th : scr.width
            height: tab.side ? scr.height : scr.th
            readonly property bool v: tab.side
        }
        Rectangle {   // a window, so the bar has something to sit beside
            x: tab.side ? scr.th + scr.width * 0.06 : scr.width * 0.1
            y: tab.side ? scr.height * 0.12 : scr.th + scr.height * 0.08
            width: scr.width * (tab.side ? 0.72 : 0.8); height: scr.height * (tab.side ? 0.76 : 0.72)
            radius: 4; color: Qt.alpha(ThemeBackend.base, 0.55); border.width: 1; border.color: Qt.alpha(ThemeBackend.text, 0.08)
        }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰕮"
            title: "Bar look"
            subtitle: "Pick how the bar is drawn. Where it sits, its size and autohide stay in General. Every design can carry Serpantinum's own widgets from Modules, or draw its own."
        }

        XSection { rootObj: tab.rootObj; text: "Style" }
        GridLayout {
            Layout.fillWidth: true
            columns: SerpLook.lookCols   // settings-overhaul: look.settings_cards
            columnSpacing: tab.rootObj.s(8)
            rowSpacing: tab.rootObj.s(8)

            LookCard {
                id: cClassic
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "classic"; title: "Classic"
                description: "The original bar, with the modules, groups and styles you set under Modules"
                Screen {
                    Rectangle { anchors.fill: parent; color: Qt.alpha(ThemeBackend.base, 0.95) }
                    Repeater {
                        model: 9
                        delegate: Rectangle {
                            required property int index
                            readonly property real p: (index < 4 ? 0.06 + index * 0.07 : index === 4 ? 0.48 : 0.62 + (index - 5) * 0.08)
                            width: tab.side ? parent.width * 0.6 : parent.height * 0.6; height: width; radius: 3
                            x: tab.side ? (parent.width - width) / 2 : parent.width * p
                            y: tab.side ? parent.height * p : (parent.height - height) / 2
                            color: index === 1 ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.surface2, 0.9)
                        }
                    }
                }
            }
            LookCard {
                id: cIslands
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "islands"; title: "Islands"
                description: "No bar, just floating rounded islands: menu and workspaces, the clock in the middle, tray and status at the end"
                Screen {
                    Repeater {
                        model: [[0.03, 0.34], [0.42, 0.16], [0.7, 0.27]]
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            readonly property real k: cIslands.hovered ? (0.5 + 0.5 * Math.sin(cIslands.t * 2 - index)) : 1
                            width: tab.side ? parent.width * 0.78 : parent.width * modelData[1]
                            height: tab.side ? parent.height * modelData[1] : parent.height * 0.78
                            x: tab.side ? (parent.width - width) / 2 : parent.width * modelData[0]
                            y: tab.side ? parent.height * modelData[0] : (parent.height - height) / 2
                            radius: Math.min(width, height) / 2
                            color: Qt.alpha(ThemeBackend.base, 0.95); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.25 + 0.4 * k)
                        }
                    }
                }
            }
            LookCard {
                id: cRail
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "rail"; title: "Rail"
                description: "Barely there: a soft shade from the screen edge, tiny workspace dots, thin tall digits and icons that light up under the pointer"
                Screen {
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: tab.side ? Gradient.Horizontal : Gradient.Vertical
                            GradientStop { position: 0; color: Qt.alpha(ThemeBackend.crust, 0.9) }
                            GradientStop { position: 1; color: "transparent" }
                        }
                    }
                    Rectangle { width: tab.side ? 1 : parent.width; height: tab.side ? parent.height : 1; x: tab.side ? parent.width - 1 : 0; y: tab.side ? 0 : parent.height - 1; color: Qt.alpha(ThemeBackend.mauve, 0.4) }
                    Repeater {
                        model: 6
                        delegate: Rectangle {
                            required property int index
                            readonly property int act: cRail.hovered ? Math.floor(cRail.t / (Math.PI * 2) * 6) % 6 : 2
                            width: 3; height: 3; radius: 1.5
                            x: tab.side ? (parent.width - width) / 2 : parent.width * (0.08 + index * 0.035)
                            y: tab.side ? parent.height * (0.08 + index * 0.035) : (parent.height - height) / 2
                            color: index === act ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.text, 0.5)
                        }
                    }
                    Rectangle {
                        readonly property int act: cRail.hovered ? Math.floor(cRail.t / (Math.PI * 2) * 6) % 6 : 2
                        width: tab.side ? 2 : parent.width * 0.03; height: tab.side ? parent.height * 0.03 : 2
                        x: tab.side ? 0 : parent.width * (0.08 + act * 0.035) - width / 3
                        y: tab.side ? parent.height * (0.08 + act * 0.035) - height / 3 : parent.height - 2
                        color: ThemeBackend.mauve
                        Behavior on x { NumberAnimation { duration: 200 } }
                        Behavior on y { NumberAnimation { duration: 200 } }
                    }
                }
            }
            LookCard {
                id: cGlass
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "glass"; title: "Glass"
                description: "One floating slab of tinted glass: a lens glides over the workspaces, a bold clock with a seconds line, the music's cover and a volume meter"
                Screen {
                    Rectangle {
                        width: parent.width * (tab.side ? 0.8 : 0.8); height: parent.height * (tab.side ? 0.96 : 0.8)
                        anchors.centerIn: parent
                        radius: Math.min(width, height) * 0.3
                        border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.45)
                        gradient: Gradient {
                            orientation: tab.side ? Gradient.Vertical : Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.tint(ThemeBackend.base, Qt.alpha(ThemeBackend.mauve, 0.3)) }
                            GradientStop { position: 0.4; color: ThemeBackend.base }
                            GradientStop { position: 1; color: Qt.tint(ThemeBackend.base, Qt.alpha(ThemeBackend.mauve, 0.18)) }
                        }
                        Rectangle {
                            readonly property real f: cGlass.hovered ? 0.5 + 0.5 * Math.sin(cGlass.t * 2) : 0.4
                            width: tab.side ? parent.width * 0.7 : parent.width * 0.05; height: tab.side ? parent.height * 0.05 : parent.height * 0.7
                            x: tab.side ? (parent.width - width) / 2 : parent.width * (0.08 + 0.2 * f)
                            y: tab.side ? parent.height * (0.08 + 0.2 * f) : (parent.height - height) / 2
                            radius: 3; color: Qt.alpha(ThemeBackend.mauve, 0.35); border.width: 1; border.color: ThemeBackend.mauve
                        }
                    }
                }
            }
            LookCard {
                id: cRibbon
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "ribbon"; title: "Ribbon"
                description: "The bar is a ribbon of your accent colour, edge to edge, with everything on it drawn dark: bead workspaces, a heavy clock with the date"
                Screen {
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: tab.side ? Gradient.Vertical : Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.lighter(ThemeBackend.mauve, 1.08) }
                            GradientStop { position: 1; color: Qt.darker(ThemeBackend.mauve, 1.18) }
                        }
                    }
                    Repeater {
                        model: 5
                        delegate: Rectangle {
                            required property int index
                            readonly property int act: cRibbon.hovered ? Math.floor(cRibbon.t / (Math.PI * 2) * 5) % 5 : 1
                            readonly property bool on: index === act
                            width: tab.side ? 4 : (on ? 9 : 4); height: tab.side ? (on ? 9 : 4) : 4; radius: 2
                            x: tab.side ? (parent.width - width) / 2 : parent.width * (0.08 + index * 0.04)
                            y: tab.side ? parent.height * (0.08 + index * 0.04) : (parent.height - height) / 2
                            color: ThemeBackend.crust; opacity: on ? 1 : 0.6
                            Behavior on width { NumberAnimation { duration: 160 } }
                            Behavior on height { NumberAnimation { duration: 160 } }
                        }
                    }
                    Rectangle { width: tab.side ? parent.width * 0.5 : parent.width * 0.08; height: tab.side ? parent.height * 0.06 : parent.height * 0.4; anchors.centerIn: parent; radius: 2; color: ThemeBackend.crust }
                }
            }
            LookCard {
                id: cNeon
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "neon"; title: "Neon"
                description: "A heads-up display: a glowing accent edge, bracket corners, diamond workspace segments, a digital clock with a blinking colon and a seconds sweep"
                Screen {
                    Rectangle { anchors.fill: parent; color: Qt.alpha(ThemeBackend.crust, 0.94) }
                    Rectangle { width: tab.side ? 2 : parent.width; height: tab.side ? parent.height : 2; x: tab.side ? parent.width - 2 : 0; y: tab.side ? 0 : parent.height - 2; color: ThemeBackend.mauve }
                    Rectangle {
                        width: tab.side ? 6 : parent.width; height: tab.side ? parent.height : 6; x: tab.side ? parent.width - 6 : 0; y: tab.side ? 0 : parent.height - 6
                        gradient: Gradient { orientation: tab.side ? Gradient.Horizontal : Gradient.Vertical; GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: Qt.alpha(ThemeBackend.mauve, 0.35) } }
                    }
                    Repeater {
                        model: 5
                        delegate: Rectangle {
                            required property int index
                            readonly property int act: cNeon.hovered ? Math.floor(cNeon.t / (Math.PI * 2) * 5) % 5 : 2
                            width: 5; height: 5; rotation: 45
                            x: tab.side ? (parent.width - width) / 2 : parent.width * (0.08 + index * 0.04)
                            y: tab.side ? parent.height * (0.08 + index * 0.04) : (parent.height - height) / 2
                            color: index === act ? ThemeBackend.mauve : "transparent"
                            border.width: 1; border.color: ThemeBackend.mauve
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: tab.side ? "13\n42" : "13:42"; horizontalAlignment: Text.AlignHCenter
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: tab.rootObj.s(8); font.weight: Font.Black; color: ThemeBackend.mauve
                        opacity: cNeon.hovered && Math.sin(cNeon.t * 6) < 0 ? 0.5 : 1
                    }
                }
            }
        }

        SettingsBlob {
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.bar_widgets"; fallback: "serpantinum"; labels: ["Serpantinum's", "The design's"]; values: ["serpantinum", "design"]; controlWidth: tab.rootObj.s(300); icon: "󰕮"; title: "Widgets"; description: "Serpantinum's: your own modules (Morph workspaces, album art, gauges, tray…) set up under Modules, inside the new design. The design's: each design draws its own simpler widgets"; searchKeywords: "bar widgets modules serpantinum faces look design" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.bar_fit"; fallback: "roomy"; labels: ["Roomy", "Compact"]; values: ["roomy", "compact"]; controlWidth: tab.rootObj.s(240); icon: "󰁌"; title: "Fit"; description: "Roomy: the design gets a little wider so your modules keep their full size inside it. Compact: the bar stays thin and the modules shrink to fit"; searchKeywords: "bar fit size icons small roomy compact width" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.bar_ws"; fallback: "dots"; labels: ["Dots", "Numbers"]; values: ["dots", "numbers"]; controlWidth: tab.rootObj.s(240); icon: "󰕰"; title: "Workspaces"; description: "Dots, or the workspace numbers, when the design draws its own widgets. Serpantinum's widgets use the style picked under Modules"; searchKeywords: "bar workspaces numbers dots look" }
        }

        XSection { rootObj: tab.rootObj; text: "Panels" }
        SettingsBlob {
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.bt_view"; fallback: "list"; labels: ["List", "Radar"]; values: ["list", "radar"]; controlWidth: tab.rootObj.s(240); icon: "󰂯"; title: "Bluetooth panel"; description: "List: connected, paired and nearby devices in rows, with battery and one button each. Radar: the original picture with devices floating around a centre"; searchKeywords: "bluetooth panel list radar devices menu look" }
        }

        XSection { rootObj: tab.rootObj; text: "Using it" }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6); Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            lineHeight: 1.3
            text: "Click the menu glyph for the launcher (right click: settings), a workspace to go there (scroll to step through), the clock for the calendar and any icon for its panel. Scroll on the volume to change it and right click it to mute. With music playing, click it to pause or play and right click it for the music panel. The new designs work on any edge; if one ever fails to load, the classic bar comes back on its own."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: ThemeBackend.subtext0
        }
    }
}
