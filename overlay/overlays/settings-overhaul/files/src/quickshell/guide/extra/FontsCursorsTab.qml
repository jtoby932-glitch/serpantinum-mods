import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: app fonts (GTK + Qt) and the pointer theme.
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property var families: (be.data && be.data.fonts) ? be.data.fonts.families : []
    readonly property var uiFont: (be.data && be.data.fonts) ? be.data.fonts.ui : ({ family: "", size: 10 })
    readonly property var monoFont: (be.data && be.data.fonts) ? be.data.fonts.mono : ({ family: "", size: 10 })
    readonly property var sizes: [9, 10, 11, 12, 13]
    function sizeIndex(v) { return tab.sizes.indexOf(Math.round(Number(v))); }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰛖"
            title: "Fonts and cursors"
            subtitle: "The font apps use for menus and text, the coding font, and the mouse pointer."
            note: "App fonts and the cursor theme are shared with the Caelestia session (GTK and Qt settings). The shell's own font is under Theme > Appearance."
        }

        XSection { rootObj: tab.rootObj; text: "App fonts" }
        SettingsBlob {
            XDropdownRow {
                rootObj: tab.rootObj
                settingId: "x_font_ui"
                icon: "󰛖"
                title: "Interface font"
                description: "Menus, buttons and text in GTK and Qt apps"
                searchKeywords: "font interface ui gtk qt apps"
                controlWidth: tab.rootObj.s(260)
                labels: tab.families
                values: tab.families
                current: tab.uiFont.family
                onPicked: function(v) { be.run(["font", "ui", v, String(tab.uiFont.size)], true); }
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_font_ui_size"
                icon: "󰛂"
                title: "Interface font size"
                searchKeywords: "font size interface"
                Switch {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    implicitWidth: tab.rootObj.s(260)
                    implicitHeight: tab.rootObj.s(32)
                    options: tab.sizes.map(String)
                    currentIndex: tab.sizeIndex(tab.uiFont.size)
                    onValueChanged: function(i, v) { if (tab.sizes[i] !== Math.round(tab.uiFont.size)) be.run(["font", "ui", tab.uiFont.family, v], true); }
                }
            }
            XDropdownRow {
                rootObj: tab.rootObj
                settingId: "x_font_mono"
                icon: "󰆍"
                title: "Monospace font"
                description: "Code editors and anything else that asks for a fixed-width font"
                searchKeywords: "font monospace code fixed terminal"
                controlWidth: tab.rootObj.s(260)
                labels: tab.families
                values: tab.families
                current: tab.monoFont.family
                onPicked: function(v) { be.run(["font", "mono", v, String(tab.monoFont.size)], true); }
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_font_mono_size"
                icon: "󰛂"
                title: "Monospace font size"
                searchKeywords: "font size monospace"
                Switch {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    implicitWidth: tab.rootObj.s(260)
                    implicitHeight: tab.rootObj.s(32)
                    options: tab.sizes.map(String)
                    currentIndex: tab.sizeIndex(tab.monoFont.size)
                    onValueChanged: function(i, v) { if (tab.sizes[i] !== Math.round(tab.monoFont.size)) be.run(["font", "mono", tab.monoFont.family, v], true); }
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Pointer" }
        SettingsBlob {
            XDropdownRow {
                rootObj: tab.rootObj
                settingId: "x_cursor_theme"
                icon: "󰇀"
                title: "Cursor theme"
                description: "Applies right away; some apps pick it up after a restart"
                searchKeywords: "cursor pointer theme mouse"
                labels: (be.data && be.data.cursors) ? be.data.cursors : []
                values: (be.data && be.data.cursors) ? be.data.cursors : []
                current: be.hv("cursor.theme", "")
                onPicked: function(v) { be.set("cursor.theme", v); }
            }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "cursor.size"; fallback: 24; labels: ["24", "32", "40", "48"]; values: [24, 32, 40, 48]; icon: "󰆾"; title: "Cursor size"; searchKeywords: "cursor size pointer big" }
        }
    }
}
