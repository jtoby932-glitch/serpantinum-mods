import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// accent-from-wallpaper: how the theme colours are taken from the wallpaper (read by Matugen.qml).
GuideTab {
    id: tab
    SerpBackend { id: be }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰏘"
            title: "Wallpaper colours"
            subtitle: "How the accent colour for the bar, widgets, popups and apps is picked from your wallpaper. Changes apply in a second or two."
        }

        XSection { rootObj: tab.rootObj; text: "Now" }
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                icon: "󰸌"
                title: "Current colours"
                description: "Accent, second and third accents, then card, background and text"
                RowLayout {
                    spacing: tab.rootObj.s(6)
                    Repeater {
                        model: [ThemeBackend.mauve, ThemeBackend.blue, ThemeBackend.teal, ThemeBackend.surface0, ThemeBackend.base, ThemeBackend.text]
                        delegate: Rectangle {
                            required property color modelData
                            implicitWidth: tab.rootObj.s(30)
                            implicitHeight: tab.rootObj.s(30)
                            radius: tab.rootObj.s(9)
                            color: modelData
                            border.width: 1
                            border.color: Qt.alpha(ThemeBackend.text, 0.15)
                            Behavior on color { ColorAnimation { duration: 400 } }
                        }
                    }
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "How it's picked" }
        SettingsBlob {
            XChoiceRow {
                rootObj: tab.rootObj; be: be
                key: "look.accent_source"; fallback: "auto"
                labels: ["Auto", "What stands out", "Most common"]; values: ["auto", "visible", "material"]
                controlWidth: tab.rootObj.s(420)
                icon: "󰈊"; title: "Accent comes from"
                description: "Auto (recommended): the wallpaper's strongest colour area, never a blend of two colours. What stands out and Most common are the older ways: the first can drift to a muddy in-between colour, the second often picks the shadows or skin"
                searchKeywords: "accent colour wallpaper matugen source green blue"
            }
            XChoiceRow {
                rootObj: tab.rootObj; be: be
                key: "look.accent_depth"; fallback: -0.2
                labels: ["Light", "Balanced", "Deep"]; values: [0.0, -0.2, -0.35]
                controlWidth: tab.rootObj.s(330)
                icon: "󰔎"; title: "Accent depth"
                description: "Light is the Material default (pale, pastel). Balanced and Deep keep more of the wallpaper's real colour; text stays easy to read"
                searchKeywords: "accent depth contrast pastel light dark colour"
            }
        }

        XSection { rootObj: tab.rootObj; text: "Desktop widgets" }
        SettingsBlob {
            XChoiceRow {
                rootObj: tab.rootObj; be: be
                key: "look.widget_halo"; fallback: "auto"
                labels: ["Auto", "Off", "Subtle", "Strong"]; values: ["auto", "off", "subtle", "strong"]
                controlWidth: tab.rootObj.s(380)
                icon: "󰈈"; title: "Widget readability"
                description: "A soft shadow around the clock, visualiser, lyrics and other widgets so they don't blend into the wallpaper. Auto makes it stronger where the wallpaper behind a widget is bright"
                searchKeywords: "widget readable contrast shadow halo clock visualiser blend wallpaper"
            }
            XChoiceRow {
                rootObj: tab.rootObj; be: be
                key: "look.lyrics_colour"; fallback: "album"
                labels: ["Album", "Wallpaper"]; values: ["album", "wallpaper"]
                controlWidth: tab.rootObj.s(240)
                icon: "󰎈"; title: "Lyrics colour"
                description: "The colour of the line being sung in the lyrics widgets: taken from the album cover, or your accent colour from the wallpaper"
                searchKeywords: "lyrics colour color album cover wallpaper accent song"
            }
        }
    }
}
