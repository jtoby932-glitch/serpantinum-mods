import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// wallpaper-studio: Settings > Theme > Wallpaper picker. The layout is Serpantinum's own setting
// (wallpaperPicker.style); the Studio options are look.wp_* in ~/.config/serp-settings/hypr.ini, read live by
// wallpaper/WallpaperStudioStyle.qml.
GuideTab {
    id: tab
    SerpBackend { id: be }

    readonly property string layoutNow: {
        let _r = Config.rawSettings;
        return Config.getSetting("wallpaperPicker.style", "classic");
    }
    readonly property bool studio: ["studio", "showcase", "compact"].indexOf(layoutNow) !== -1

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰋩"
            title: "Wallpaper picker"
            subtitle: "How the wallpaper picker (Super+W) looks and behaves. The wallpaper folder, online search, slideshow and transitions are on Folder & slideshow."
        }

        XSection { rootObj: tab.rootObj; text: "Layout" }
        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: tab.rootObj.s(8)
            rowSpacing: tab.rootObj.s(8)
            Repeater {
                model: [
                    { kind: "studio", title: "Studio", desc: "Big preview with details and theme colours beside a grid of thumbnails" },
                    { kind: "showcase", title: "Showcase", desc: "The wallpaper fills the panel, with a filmstrip underneath" },
                    { kind: "compact", title: "Compact", desc: "A low bar at the bottom: one row of thumbnails, the desktop stays visible" },
                    { kind: "grid", title: "Grid", desc: "Thumbnails only, across the screen" },
                    { kind: "gallery", title: "Gallery", desc: "A sliding row with the selected one large" },
                    { kind: "classic", title: "Classic", desc: "The original slanted strip" }
                ]
                delegate: XPickerLayoutCard {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    rootObj: tab.rootObj
                    kind: modelData.kind
                    title: modelData.title
                    description: modelData.desc
                    selected: tab.layoutNow === modelData.kind
                    onPicked: if (tab.layoutNow !== modelData.kind) Config.setSetting("wallpaperPicker.style", modelData.kind)
                }
            }
        }
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_wp_open"
                icon: "󰸉"
                title: "Try it"
                description: "Opens the picker with the settings on this page"
                searchKeywords: "open wallpaper picker"
                Rectangle {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    implicitWidth: openTxt.implicitWidth + tab.rootObj.s(28)
                    implicitHeight: tab.rootObj.s(34)
                    radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(10))
                    color: openMouse.containsMouse ? Qt.lighter(ThemeBackend.mauve, 1.1) : ThemeBackend.mauve
                    Text {
                        id: openTxt
                        anchors.centerIn: parent
                        text: "Open picker"
                        font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); font.weight: Font.Bold
                        color: ThemeBackend.crust
                    }
                    MouseArea {
                        id: openMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["serpantinum", "msg", "toggle", "wallpaper"])
                    }
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Studio, Showcase and Compact" }
        Text {
            visible: !tab.studio
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: "These apply to the Studio, Showcase and Compact layouts."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: ThemeBackend.subtext0
        }
        SettingsBlob {
            opacity: tab.studio ? 1 : 0.55
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.wp_preview"; fallback: true; icon: "󰋩"; title: "Big preview (Studio)"; description: "Show the selected wallpaper large on the left, with its name, colours, Apply, favourite and recently used wallpapers"; searchKeywords: "wallpaper preview big panel" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.wp_palette"; fallback: true; icon: "󰏘"; title: "Theme colours"; description: "Show the colours the bar, widgets and apps would get from the selected wallpaper. Click a colour to copy it"; searchKeywords: "wallpaper palette colours theme preview accent" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.wp_anim"; fallback: "full"; labels: ["Full", "Subtle", "Off"]; values: ["full", "subtle", "off"]; controlWidth: tab.rootObj.s(300); icon: "󰑮"; title: "Animations"; description: "Panel slide-in, thumbnails rippling in, cross-fades, a slow drift on the preview and a tick when applied"; searchKeywords: "wallpaper picker animation motion" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.wp_thumb"; fallback: "medium"; labels: ["Small", "Medium", "Large"]; values: ["small", "medium", "large"]; controlWidth: tab.rootObj.s(300); icon: "󰕮"; title: "Thumbnail size"; description: "Smaller fits more wallpapers in the grid or filmstrip"; searchKeywords: "wallpaper thumbnail size columns" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.wp_names"; fallback: "hover"; labels: ["On hover", "Always", "Never"]; values: ["hover", "always", "never"]; controlWidth: tab.rootObj.s(300); icon: "󰗴"; title: "Wallpaper names"; description: "Name along the bottom of each thumbnail"; searchKeywords: "wallpaper names labels thumbnails" }
        }

        XSection { rootObj: tab.rootObj; text: "Behaviour" }
        SettingsBlob {
            opacity: tab.studio ? 1 : 0.55
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.wp_click"; fallback: "select"; labels: ["Preview first", "Apply straight away"]; values: ["select", "apply"]; controlWidth: tab.rootObj.s(360); icon: "󰍽"; title: "Clicking a thumbnail"; description: "Preview first: a click shows it in the preview, double-click or Enter applies it"; searchKeywords: "wallpaper click apply select preview double" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.wp_close"; fallback: false; icon: "󰅖"; title: "Close after applying"; description: "Close the picker as soon as a wallpaper is set"; searchKeywords: "wallpaper picker close after apply" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.wp_start"; fallback: "all"; labels: ["All", "Favourites", "Recent"]; values: ["all", "favorites", "recent"]; controlWidth: tab.rootObj.s(340); icon: "󰋑"; title: "Opens on"; description: "Which list the picker shows first"; searchKeywords: "wallpaper picker start favourites recent all" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.wp_stars"; fallback: true; icon: "󰙴"; title: "Shooting stars"; description: "Stars behind the picker panel, tinted with the accent"; searchKeywords: "wallpaper picker stars animation" }
        }

        XSection { rootObj: tab.rootObj; text: "Keys" }
        SettingsBlob {
            Repeater {
                model: [
                    ["Super+W", "Open or close the picker"],
                    ["Arrows", "Move between wallpapers"],
                    ["Enter", "Apply the selected wallpaper"],
                    ["F", "Add to or remove from favourites"],
                    ["R", "Apply a random wallpaper (Studio)"],
                    ["Tab / Shift+Tab", "Next / previous list: all, favourites, recent, videos, colours"],
                    ["Esc", "Close"]
                ]
                delegate: SettingsRow {
                    id: keyRow
                    required property var modelData
                    rootObj: tab.rootObj
                    settingId: "x_wp_key_" + modelData[0]
                    title: modelData[1]
                    searchKeywords: "wallpaper picker keys shortcut " + modelData[0]
                    Rectangle {
                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        implicitWidth: keyTxt.implicitWidth + tab.rootObj.s(20)
                        implicitHeight: tab.rootObj.s(28)
                        radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(8))
                        color: Qt.alpha(ThemeBackend.mauve, 0.16)
                        border.width: tab.rootObj.s(1); border.color: Qt.alpha(ThemeBackend.mauve, 0.45)
                        Text { id: keyTxt; anchors.centerIn: parent; text: keyRow.modelData[0]; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); font.weight: Font.Bold; color: ThemeBackend.text }
                    }
                }
            }
        }
    }
}
