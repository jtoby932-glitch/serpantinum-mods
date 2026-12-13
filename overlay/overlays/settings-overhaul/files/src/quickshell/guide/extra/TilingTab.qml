import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// settings-overhaul: tiling modes with a live picture of each, plus the options of the chosen mode.
GuideTab {
    id: tab
    SerpBackend { id: be }

    readonly property string layout: String(be.hv("general.layout", "dwindle"))
    readonly property bool floating: be.hv("tiling.float_all", false) === true
    readonly property string orientation: String(be.hv("master.orientation", "left"))
    readonly property real mfact: Number(be.hv("master.mfact", 0.55))
    readonly property int forceSplit: Number(be.hv("dwindle.force_split", 0))
    readonly property bool golden: Number(be.hv("dwindle.default_split_ratio", 1.0)) > 1.1
    readonly property bool centerAlways: Number(be.hv("master.slave_count_for_center_master", 2)) === 0

    readonly property var groups: [
        { name: "Spirals", cols: 4, modes: [
            { title: "Spiral", core: true, kind: "dwindle", ratio: 0.5, mirrored: false, desc: "Each new window splits the newest one in half, spiralling inwards." },
            { title: "Golden spiral", kind: "dwindle", ratio: 0.618, mirrored: false, desc: "The older window keeps 62% at every split, so earlier windows stay bigger." },
            { title: "Mirrored spiral", kind: "dwindle", ratio: 0.5, mirrored: true, desc: "New windows open on the left and top; the spiral turns the other way." },
            { title: "Golden mirrored", kind: "dwindle", ratio: 0.618, mirrored: true, desc: "Golden proportions, spiralling to the left." }
        ] },
        { name: "Main window", cols: 3, modes: [
            { title: "Main + stack", kind: "master", side: "left", desc: "One big window on the left, the rest stacked on the right." },
            { title: "Stack + main", kind: "master", side: "right", desc: "The big window on the right, the stack on the left." },
            { title: "Main on top", core: true, kind: "master", side: "top", desc: "A wide window across the top, the others side by side below." },
            { title: "Main at bottom", kind: "master", side: "bottom", desc: "A wide window along the bottom, the others side by side above." },
            { title: "Centred", core: true, kind: "master", side: "center", always: false, desc: "Main window in the middle once there are three windows; with two it sits on the left." },
            { title: "Centred, always", kind: "master", side: "center", always: true, desc: "Main window stays in the middle even with just two windows." }
        ] },
        { name: "No tiling", cols: 4, modes: [
            { title: "Floating", core: true, kind: "float", desc: "No tiling: every window opens where it likes and you move and size it yourself." }
        ] }
    ]

    // look.tiling_all=false (default) shows just Spiral, Main on top and Centred, plus whichever mode is in use;
    // "Show every layout" below brings back all ten.
    readonly property bool showAll: be.hv("look.tiling_all", false) === true
    readonly property var shownGroups: {
        if (showAll) return groups;
        let ms = [];
        for (let g of groups) for (let m of g.modes) if (m.core || isCurrent(m)) ms.push(m);
        return [{ name: "Layouts", cols: Math.min(4, ms.length), modes: ms }];
    }

    function isCurrent(m) {
        if (m.kind === "float") return be.hv("tiling.float_all", false) === true;
        if (be.hv("tiling.float_all", false) === true || tab.layout !== m.kind) return false;
        if (m.kind === "dwindle")
            return (tab.forceSplit === 1) === m.mirrored && tab.golden === (m.ratio > 0.55);
        if (tab.orientation !== m.side) return false;
        return m.side !== "center" || tab.centerAlways === m.always;
    }

    function pick(m) {
        if (m.kind === "float") { be.setMany({ "tiling.float_all": true }); return; }
        let o = { "general.layout": m.kind, "tiling.float_all": false };
        if (m.kind === "dwindle") {
            o["dwindle.default_split_ratio"] = m.ratio > 0.55 ? 1.236 : 1.0;
            if (m.mirrored) o["dwindle.force_split"] = 1;
            else if (tab.forceSplit === 1) o["dwindle.force_split"] = 2;
        } else {
            o["master.orientation"] = m.side;
            o["master.new_status"] = "slave";
            if (m.side === "center") o["master.slave_count_for_center_master"] = m.always ? 0 : 2;
        }
        be.setMany(o);
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰕴"
            title: "Tiling"
            subtitle: "How windows arrange themselves. Hover a picture to watch four windows open; click to use it. Applies instantly to every workspace."
        }

        Repeater {
            model: tab.shownGroups
            delegate: ColumnLayout {
                id: grp
                required property var modelData
                Layout.fillWidth: true
                spacing: tab.rootObj.s(8)
                XSection { rootObj: tab.rootObj; text: grp.modelData.name }
                GridLayout {
                    Layout.fillWidth: true
                    columns: grp.modelData.cols
                    columnSpacing: tab.rootObj.s(8)
                    rowSpacing: tab.rootObj.s(8)
                    Repeater {
                        model: grp.modelData.modes
                        delegate: XLayoutCard {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignTop
                            rootObj: tab.rootObj
                            title: modelData.title
                            description: modelData.desc
                            kind: modelData.kind
                            side: modelData.side || ""
                            ratio: modelData.ratio || 0.5
                            mirrored: !!modelData.mirrored
                            centerAlways: !!modelData.always
                            mfact: tab.mfact
                            selected: tab.isCurrent(modelData)
                            onPicked: if (!selected) tab.pick(modelData)
                        }
                    }
                }
            }
        }

        XSection { rootObj: tab.rootObj; text: "Every mode" }
        SettingsBlob {
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.tiling_all"; fallback: false; icon: "󰕰"; title: "Show every layout"; description: "Off keeps the list short: Spiral, Main on top and Centred. On adds the golden and mirrored spirals and the other main-window sides"; searchKeywords: "tiling layouts all more golden mirrored stack bottom" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "layout.single_window_aspect_ratio"; fallback: "0 0"; labels: ["Fill", "4:3", "3:2", "Square"]; values: ["0 0", "4 3", "3 2", "1 1"]; controlWidth: tab.rootObj.s(300); icon: "󰹑"; title: "A lone window"; description: "Fill the screen, or keep a centred shape so one window isn't stretched edge to edge"; searchKeywords: "single window aspect ratio lone centre" }
        }

        XSection { rootObj: tab.rootObj; text: "Floating options"; visible: tab.floating }
        SettingsBlob {
            visible: tab.floating
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "tiling.float_size"; fallback: "shapes"; labels: ["Mixed shapes", "App's own size"]; values: ["shapes", "app"]; controlWidth: tab.rootObj.s(300); icon: "󰕰"; title: "New windows open as"; description: "Mixed shapes opens each new window as a different landscape, portrait or square size, staggered so they don't all fill the screen. Either way windows are kept clear of the bar"; searchKeywords: "floating window size shapes squares rectangles no tiling" }
        }

        XSection { rootObj: tab.rootObj; text: "Spiral options"; visible: tab.layout === "dwindle" && !tab.floating }
        SettingsBlob {
            visible: tab.layout === "dwindle" && !tab.floating
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "dwindle.force_split"; fallback: 0; labels: ["Follow mouse", "Left / top (mirrored)", "Right / bottom"]; values: [0, 1, 2]; controlWidth: tab.rootObj.s(330); icon: "󰕴"; title: "New window goes"; description: "Which half of the split a new window takes"; searchKeywords: "dwindle split side new window" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "dwindle.preserve_split"; fallback: false; icon: "󰕭"; title: "Keep split direction"; description: "Resizing or closing windows won't flip side-by-side splits into stacked ones"; searchKeywords: "preserve split dwindle" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "dwindle.smart_split"; fallback: false; icon: "󰆽"; title: "Split toward the pointer"; description: "The new window opens on the edge of the window your mouse is nearest"; searchKeywords: "smart split mouse dwindle" }
        }

        XSection { rootObj: tab.rootObj; text: "Main window options"; visible: tab.layout === "master" && !tab.floating }
        SettingsBlob {
            visible: tab.layout === "master" && !tab.floating
            XSliderRow { rootObj: tab.rootObj; be: be; key: "master.mfact"; fallback: 0.55; from: 0.3; to: 0.8; stepSize: 0.05; format: function(v) { return Math.round(v * 100) + "%"; }; icon: "󰯌"; title: "Main window size"; description: "Share of the screen the main window takes"; searchKeywords: "master size mfact width" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "master.new_status"; fallback: "slave"; labels: ["Join the stack", "Become main"]; values: ["slave", "master"]; controlWidth: tab.rootObj.s(260); icon: "󰐕"; title: "New windows"; description: "Whether a new window takes over the main spot"; searchKeywords: "master new window status" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "master.new_on_top"; fallback: false; icon: "󰁝"; title: "New windows at the top of the stack"; searchKeywords: "master new on top stack" }
        }

        XSection { rootObj: tab.rootObj; text: "Keys" }
        SettingsBlob {
            Repeater {
                model: [
                    { keys: ["SUPER", "Tab"], what: "Next window", where: "Main window modes" },
                    { keys: ["SUPER", "SHIFT", "Tab"], what: "Previous window", where: "Main window modes" },
                    { keys: ["SUPER", "J"], what: "Flip a split between side by side and stacked", where: "Spiral" },
                    { keys: ["SUPER", "K"], what: "Swap the focused window with the main one", where: "Main + stack modes" },
                    { keys: ["SUPER", "Arrows"], what: "Move focus", where: "Every mode" }
                ]
                delegate: SettingsRow {
                    required property var modelData
                    rootObj: tab.rootObj
                    icon: "󰌌"
                    title: modelData.what
                    description: modelData.where
                    RowLayout {
                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        spacing: tab.rootObj.s(4)
                        Repeater {
                            model: modelData.keys
                            delegate: Rectangle {
                                required property var modelData
                                implicitWidth: kt.implicitWidth + tab.rootObj.s(16)
                                implicitHeight: tab.rootObj.s(26)
                                radius: tab.rootObj.s(7)
                                color: Qt.alpha(ThemeBackend.surface2, 0.6)
                                border.width: 1
                                border.color: Qt.alpha(ThemeBackend.text, 0.12)
                                Text {
                                    id: kt
                                    anchors.centerIn: parent
                                    text: modelData
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: tab.rootObj.s(11)
                                    font.bold: true
                                    color: ThemeBackend.text
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
