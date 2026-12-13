import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// launcher-styles: Settings > Launcher > Look. look.launcher_* in ~/.config/serp-settings/hypr.ini, read by
// launcherstyles/LauncherStyleWatch.qml. Classic is Serpantinum's own launcher; its options stay on the
// "Classic options" page.
GuideTab {
    id: tab
    SerpBackend { id: be }

    readonly property string styleNow: String(be.hv("look.launcher_style", "prism"))
    readonly property var known: ["prism", "orbit", "carousel", "signal", "classic"]
    readonly property string shellQml: Quickshell.env("HOME") + "/.local/share/serpantinum/current/src/quickshell/Shell.qml"

    QtObject { id: spin; property real v: 0 }
    NumberAnimation { target: spin; property: "v"; from: 0; to: Math.PI * 2; duration: 6000; loops: Animation.Infinite; running: true }

    component StyleCard: Rectangle {
        id: sc
        property string kind: "prism"
        property string title: ""
        property string description: ""
        readonly property bool selected: tab.styleNow === sc.kind || (sc.kind === "prism" && tab.known.indexOf(tab.styleNow) < 0)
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
                // prism: a glowing bar and tiles that bob on hover
                Item {
                    anchors.fill: parent
                    visible: sc.kind === "prism"
                    Rectangle {
                        x: mini.width * 0.15; y: mini.height * 0.14; width: mini.width * 0.7; height: mini.height * 0.14
                        radius: height / 2; color: Qt.alpha(ThemeBackend.base, 0.9)
                        border.width: Math.max(1, tab.rootObj.s(1.5)); border.color: ThemeBackend.mauve
                        Rectangle { x: parent.height * 0.4; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.3; height: parent.height * 0.22; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.5) }
                    }
                    Repeater {
                        model: 10
                        delegate: Rectangle {
                            required property int index
                            readonly property real cw: mini.width * 0.7 / 5
                            width: cw * 0.84; height: width * 0.92
                            x: mini.width * 0.15 + (index % 5) * cw + cw * 0.08
                            y: mini.height * (index < 5 ? 0.38 : 0.66) - (scHover.hovered ? Math.max(0, Math.sin(spin.v * 2 - index * 0.5)) * mini.height * 0.04 : 0)
                            radius: width * 0.22
                            color: index === 2 ? Qt.alpha(ThemeBackend.mauve, 0.35) : Qt.alpha(ThemeBackend.base, 0.85)
                            border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, index === 2 ? 1 : 0.25)
                            Rectangle { anchors.centerIn: parent; width: parent.width * 0.4; height: width; radius: width * 0.3; color: Qt.alpha(ThemeBackend.mauve, 0.7) }
                        }
                    }
                }
                // orbit: a core with moons going round on hover
                Item {
                    anchors.fill: parent
                    visible: sc.kind === "orbit"
                    readonly property real cx: mini.width / 2
                    readonly property real cy: mini.height * 0.46
                    Rectangle {
                        width: mini.width * 0.76; height: width * 0.34; radius: height / 2
                        x: parent.cx - width / 2; y: parent.cy - height / 2
                        color: "transparent"; border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.45)
                    }
                    Repeater {
                        model: 8
                        delegate: Rectangle {
                            required property int index
                            readonly property real a: index * Math.PI / 4 + (scHover.hovered ? spin.v : 0) + Math.PI / 2
                            readonly property real d: (Math.sin(a) + 1) / 2
                            width: mini.height * (0.07 + 0.07 * d); height: width; radius: width / 2
                            x: parent.cx + Math.cos(a) * mini.width * 0.38 - width / 2
                            y: parent.cy + Math.sin(a) * mini.width * 0.13 - height / 2
                            z: Math.sin(a) < 0 ? 0 : 2
                            opacity: 0.4 + 0.6 * d
                            color: Qt.alpha(ThemeBackend.mauve, 0.85)
                        }
                    }
                    Rectangle {
                        z: 1
                        width: mini.height * 0.3; height: width; radius: width / 2
                        x: parent.cx - width / 2; y: parent.cy - height / 2
                        color: Qt.alpha(ThemeBackend.base, 0.95)
                        border.width: Math.max(1, tab.rootObj.s(2)); border.color: ThemeBackend.mauve
                    }
                    Rectangle { x: parent.cx - width / 2; y: mini.height * 0.8; width: mini.width * 0.26; height: mini.height * 0.06; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.55) }
                }
                // carousel: cards on a shelf, sliding on hover
                Item {
                    anchors.fill: parent
                    visible: sc.kind === "carousel"
                    Rectangle { x: mini.width * 0.1; y: mini.height * 0.66; width: mini.width * 0.8; height: 1; color: Qt.alpha(ThemeBackend.mauve, 0.7) }
                    Repeater {
                        model: 7
                        delegate: Rectangle {
                            required property int index
                            readonly property real d: index - 3 + (scHover.hovered ? Math.sin(spin.v) * 0.8 : 0)
                            readonly property real ad: Math.abs(d)
                            width: mini.height * 0.3 * (1 - 0.2 * Math.min(1, ad)); height: width
                            x: mini.width / 2 - width / 2 + (ad <= 1 ? d * mini.height * 0.36 : (d / ad) * (mini.height * 0.36 + (ad - 1) * mini.height * 0.16))
                            y: mini.height * 0.62 - height
                            z: 10 - ad
                            radius: width * 0.2
                            opacity: Math.max(0, 1 - Math.max(0, ad - 2) / 1.5)
                            color: ad < 0.5 ? Qt.alpha(ThemeBackend.mauve, 0.4) : Qt.alpha(ThemeBackend.base, 0.9)
                            border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, ad < 0.5 ? 1 : 0.3)
                            transform: Rotation { origin.x: width / 2; axis { x: 0; y: 1; z: 0 } angle: -Math.max(-1, Math.min(1, d)) * 55 }
                        }
                    }
                    Rectangle { x: mini.width * 0.37; y: mini.height * 0.76; width: mini.width * 0.26; height: mini.height * 0.06; radius: 2; color: Qt.alpha(ThemeBackend.text, 0.55) }
                }
                // signal: a green-screen terminal with a moving selection
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: mini.height * 0.08
                    visible: sc.kind === "signal"
                    radius: mini.height * 0.06
                    color: Qt.darker(ThemeBackend.mauve, 9)
                    border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.4)
                    Column {
                        x: parent.width * 0.06; y: parent.height * 0.1; spacing: parent.height * 0.045
                        Repeater {
                            model: 7
                            delegate: Rectangle {
                                required property int index
                                readonly property bool on: index - 2 === Math.floor((scHover.hovered ? spin.v / (Math.PI * 2) * 5 : 0)) % 5
                                width: mini.width * (index < 2 ? 0.35 : 0.72) * (index === 1 ? 0.6 : 1); height: mini.height * 0.06
                                color: index >= 2 && on ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, index < 2 ? 0.35 : 0.55)
                            }
                        }
                    }
                    Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.width: 0
                        gradient: Gradient { GradientStop { position: 0; color: Qt.alpha("#ffffff", 0.05) } GradientStop { position: 0.4; color: "transparent" } } }
                }
                // classic: a plain list
                Item {
                    anchors.fill: parent
                    visible: sc.kind === "classic"
                    Rectangle {
                        x: mini.width * 0.2; y: mini.height * 0.1; width: mini.width * 0.6; height: mini.height * 0.8
                        radius: tab.rootObj.s(6); color: Qt.alpha(ThemeBackend.base, 0.85); border.width: 1; border.color: Qt.alpha(ThemeBackend.text, 0.2)
                        Column {
                            x: parent.width * 0.08; y: parent.height * 0.1; spacing: parent.height * 0.07
                            Repeater {
                                model: 5
                                delegate: Rectangle { required property int index; width: mini.width * 0.6 * (index === 0 ? 0.84 : 0.6); height: mini.height * 0.07; radius: 2; color: Qt.alpha(ThemeBackend.text, index === 0 ? 0.5 : 0.25) }
                            }
                        }
                    }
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
        TapHandler { onTapped: if (!sc.selected) be.set("look.launcher_style", sc.kind) }
    }

    component ActionButton: Rectangle {
        id: ab
        property string label: ""
        signal clicked()
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        implicitWidth: abTxt.implicitWidth + tab.rootObj.s(28)
        implicitHeight: tab.rootObj.s(34)
        radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(10))
        color: abMouse.containsMouse ? Qt.lighter(ThemeBackend.mauve, 1.1) : ThemeBackend.mauve
        Text { id: abTxt; anchors.centerIn: parent; text: ab.label; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); font.weight: Font.Bold; color: ThemeBackend.crust }
        MouseArea { id: abMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ab.clicked() }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰵆"
            title: "Launcher"
            subtitle: "How the launcher (Super+D) looks. The new styles search everything from one box: apps, Settings pages, open windows, files and maths. Start with > to run a command, ? to search the web, : for emoji."
        }

        XSection { rootObj: tab.rootObj; text: "Style" }
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: tab.rootObj.s(8)
            rowSpacing: tab.rootObj.s(8)
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "prism"; title: "Prism"
                description: "A glass bar with light running through it as you type. Your most used apps flip up as tiles; results cascade in as cards, and the chosen one leans towards you"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "orbit"; title: "Orbit"
                description: "A glowing core in the middle of the screen with your apps circling it as moons. The arrows spin the orbit to bring the one you want to the front"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "carousel"; title: "Carousel"
                description: "Big app cards on a glossy shelf with reflections, the chosen one facing you and the rest turned away. The arrows or the wheel slide the shelf"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "signal"; title: "Signal"
                description: "An old CRT terminal, like the Signal lock screen. It switches on from a line, results type themselves out, and every key tears the picture"
            }
            StyleCard {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                kind: "classic"; title: "Classic"
                description: "Serpantinum's own launcher with its tabs for apps, files, emoji and windows. Its options are on the Classic options page"
            }
        }
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_launcher_try"
                icon: "󰈈"
                title: "Try it"
                description: "Opens the launcher. Tab shows the chosen app's quick actions, like a private window for Firefox"
                searchKeywords: "launcher preview try"
                ActionButton { label: "Open launcher"; onClicked: Quickshell.execDetached(["quickshell", "-p", tab.shellQml, "ipc", "call", "main", "handleCommand", "toggle", "launcher", ""]) }
            }
        }

        XSection { rootObj: tab.rootObj; text: "New styles" }
        SettingsBlob {
            opacity: tab.styleNow === "classic" ? 0.55 : 1
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.launcher_classic"; fallback: "refined"; labels: ["Refined", "Original"]; values: ["refined", "original"]; controlWidth: tab.rootObj.s(280); icon: "󰍉"; title: "Classic launcher design"; description: "Refined gives the Classic launcher a proper search box with an icon and a soft tinted highlight. Original is how it came"; searchKeywords: "launcher classic search box highlight design" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.launcher_anim"; fallback: "full"; labels: ["Full", "Calm", "Off"]; values: ["full", "calm", "off"]; controlWidth: tab.rootObj.s(280); icon: "󰑮"; title: "Animations"; description: "Tiles flipping, cards cascading, the orbit spinning, the shelf sliding and the tube switching on. Calm slows them down, Off shows everything at once"; searchKeywords: "launcher animation motion" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.launcher_dim"; fallback: true; icon: "󰃟"; title: "Dim the desktop"; description: "Darkens what's behind the launcher while it's open"; searchKeywords: "launcher dim background" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.nav_wasd"; fallback: true; icon: "󰌌"; title: "Move with Alt + W A S D"; description: "Hold Alt and use W A S D like the arrow keys. Plain letters always go to the search. The same switch turns W A S D on in the Super menu"; searchKeywords: "wasd keys keyboard arrows navigate launcher" }
        }

        XSection { rootObj: tab.rootObj; text: "If something goes wrong" }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6)
            Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            text: "If a style ever fails to load, the classic launcher opens instead, so Super+D always works."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            lineHeight: 1.3
            color: ThemeBackend.subtext0
        }
    }
}
