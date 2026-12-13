import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// dock-styles: Settings > Dock > Look. look.dock_style in ~/.config/serp-settings/hypr.ini, read by
// dock/DockWindowState.qml. Only the drawing changes; pinning, dragging, menus and autohide stay the same.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property string key: "look.dock_style"

    // five pretend apps along the bottom of a pretend screen; `kind` picks how they're drawn
    component Sketch: Item {
        id: sk
        property var card
        property string kind: "classic"
        anchors.fill: parent
        readonly property real sz: Math.round(height * 0.17)
        readonly property real gap: Math.round(sz * 0.3)
        readonly property real rowW: 5 * sz + 4 * gap
        readonly property real x0: (width - rowW) / 2
        readonly property real y0: height - sz - Math.round(height * 0.12)
        readonly property int hot: sk.card && sk.card.hovered ? Math.floor(sk.card.t / (Math.PI * 2) * 10) % 5 : -1
        readonly property var tints: [ThemeBackend.blue, ThemeBackend.peach, ThemeBackend.green, ThemeBackend.mauve, ThemeBackend.red]
        Rectangle {   // classic: the panel
            visible: sk.kind === "classic"
            x: sk.x0 - sk.gap; y: sk.y0 - sk.gap * 0.8; width: sk.rowW + sk.gap * 2; height: sk.sz + sk.gap * 1.6
            radius: sk.gap; color: Qt.alpha(ThemeBackend.base, 0.95)
        }
        Rectangle {   // neon: the glowing panel
            visible: sk.kind === "neon"
            x: sk.x0 - sk.gap; y: sk.y0 - sk.gap * 0.8; width: sk.rowW + sk.gap * 2; height: sk.sz + sk.gap * 1.6
            radius: sk.gap * 1.2; color: Qt.alpha(ThemeBackend.crust, 0.95)
            border.width: 1.5; border.color: ThemeBackend.mauve
            Rectangle { anchors.fill: parent; anchors.margins: -3; radius: parent.radius + 3; color: "transparent"; border.width: 3; border.color: Qt.alpha(ThemeBackend.mauve, 0.15) }
        }
        Rectangle {   // shelf
            visible: sk.kind === "shelf"
            x: sk.x0 - sk.gap; y: sk.y0 + sk.sz * 0.55; width: sk.rowW + sk.gap * 2; height: sk.sz * 0.62
            radius: sk.gap * 0.8; border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.35)
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.tint(ThemeBackend.base, Qt.alpha(ThemeBackend.mauve, 0.3)) }
                GradientStop { position: 1; color: ThemeBackend.base }
            }
            Rectangle { x: parent.radius; width: parent.width - parent.radius * 2; height: 1.5; color: Qt.alpha(ThemeBackend.mauve, 0.8) }
        }
        Repeater {
            model: 5
            delegate: Item {
                required property int index
                readonly property bool hot: index === sk.hot
                readonly property bool running: index === 0 || index === 2 || index === 3
                x: sk.x0 + index * (sk.sz + sk.gap); y: sk.y0 - (hot ? sk.sz * 0.2 : 0)
                width: sk.sz; height: sk.sz
                scale: hot ? 1.25 : 1
                Behavior on scale { NumberAnimation { duration: 160 } }
                Behavior on y { NumberAnimation { duration: 160 } }
                Rectangle {   // the tile (classic: rounded square; bubbles: circle with a ring when running; tiles: accent glass)
                    visible: sk.kind === "classic" || sk.kind === "bubbles" || sk.kind === "tiles" || (sk.kind === "neon" && index === 0)
                    anchors.fill: parent
                    radius: sk.kind === "bubbles" ? width / 2 : width * 0.28
                    color: sk.kind === "neon" ? "transparent" : ThemeBackend.surface0
                    gradient: sk.kind === "tiles" ? tileG : null
                    Gradient {
                        id: tileG
                        GradientStop { position: 0; color: Qt.tint(ThemeBackend.surface0, Qt.alpha(ThemeBackend.mauve, 0.45)) }
                        GradientStop { position: 1; color: ThemeBackend.crust }
                    }
                    border.width: (sk.kind === "bubbles" && parent.running) || sk.kind === "tiles" || sk.kind === "neon" ? (index === 0 ? 2 : 1) : 0
                    border.color: index === 0 ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, 0.5)
                }
                Rectangle {   // the "icon"
                    anchors.centerIn: parent
                    width: parent.width * 0.58; height: width; radius: width * 0.3
                    color: sk.tints[index]
                }
                Rectangle {   // running mark
                    visible: parent.running && sk.kind !== "bubbles"
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: sk.kind === "tiles" ? parent.height - height - 3 : parent.height + (sk.kind === "classic" ? 1 : 2)
                    width: (sk.kind === "minimal" || sk.kind === "neon") ? (index === 0 ? parent.width * 0.6 : parent.width * 0.22) : (sk.kind === "shelf" ? 4 : (index === 0 ? parent.width * 0.3 : 3))
                    height: sk.kind === "minimal" ? 2 : (sk.kind === "shelf" ? 4 : 2)
                    radius: height / 2
                    color: index === 0 || sk.kind === "neon" ? ThemeBackend.mauve : (sk.kind === "minimal" ? Qt.alpha(ThemeBackend.mauve, 0.55) : ThemeBackend.subtext0)
                }
            }
        }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰏘"
            title: "Dock look"
            subtitle: "Pick how the dock is drawn. The apps, pinning, dragging, right-click menus, size and autohide stay the same in every look; those are under General."
        }

        XSection { rootObj: tab.rootObj; text: "Style" }
        GridLayout {
            Layout.fillWidth: true
            columns: SerpLook.lookCols   // settings-overhaul: look.settings_cards
            columnSpacing: tab.rootObj.s(8)
            rowSpacing: tab.rootObj.s(8)

            LookCard {
                id: c1
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "classic"; title: "Classic"
                description: "The original: a panel of rounded tiles with dots under running apps"
                Sketch { card: c1; kind: "classic" }
            }
            LookCard {
                id: c2
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "shelf"; title: "Shelf"
                description: "The icons stand on a glass shelf with a lit lip, and running apps glow with a dot of the accent"
                Sketch { card: c2; kind: "shelf" }
            }
            LookCard {
                id: c3
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "bubbles"; title: "Bubbles"
                description: "Each app in its own round bubble, no panel. A ring shows it's running; the focused one's ring is the accent"
                Sketch { card: c3; kind: "bubbles" }
            }
            LookCard {
                id: c4
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "minimal"; title: "Minimal"
                description: "Just the icons. An accent line under running apps, longer under the one you're using"
                Sketch { card: c4; kind: "minimal" }
            }
            LookCard {
                id: c5
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "tiles"; title: "Tiles"
                description: "Every app on a tile of tinted glass lit from above with a fine rim; a dot inside shows it runs, a bar marks the one you're using"
                Sketch { card: c5; kind: "tiles" }
            }
            LookCard {
                id: c6
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "neon"; title: "Neon"
                description: "A dark panel with a glowing accent outline; glowing lines under running apps and a lit frame round the focused one"
                Sketch { card: c6; kind: "neon" }
            }
        }
    }
}
