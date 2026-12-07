import QtQuick
import "../../"

// bar-styles: Serpantinum's own bar modules, in the order and zones set in Settings > Bar (start / centre / end),
// laid out inside a Claude bar design. The design draws the bar itself; this draws the entries on it.
Item {
    id: f
    property var bar
    property string chrome: "islands"
    property real margin: Math.round(Scaler.s(6))
    property real across: 30
    property real gap: Math.round(Scaler.s(6))
    readonly property bool v: f.bar ? f.bar.isVertical : false

    readonly property var zones: {
        let ms = (Config.rawSettings && Config.rawSettings.bar && Config.rawSettings.bar.modules) ? Config.rawSettings.bar.modules : null;
        let fix = a => Array.isArray(a) ? a.filter(x => x !== null && x !== undefined && (!Array.isArray(x) || x.length > 0)).map(x => Array.isArray(x) ? x : [x]) : [];
        if (!ms) return { left: [["left"], ["workspaces"]], center: [["timedate"]], right: [["tray"], ["wifi", "vol"]] };
        return { left: fix(ms.left), center: fix(ms.center), right: fix(ms.right) };
    }

    property real intro: 0
    NumberAnimation on intro { from: 0; to: 1; duration: 1100; easing.type: Easing.OutCubic }

    component Zone: Grid {
        id: z
        property var entries: []
        property int base: 0
        columns: f.v ? 1 : 100
        spacing: f.gap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        move: Transition { NumberAnimation { properties: "x,y"; duration: 240; easing.type: Easing.OutCubic } }
        Repeater {
            model: z.entries
            delegate: FaceEntry {
                required property var modelData
                required property int index
                bar: f.bar
                ids: modelData
                chrome: f.chrome
                across: f.across
                first: index === 0
                intro: f.intro
                order: z.base + index
            }
        }
    }

    // start and end hug their edges; the centre stays centred while there is room, and is pushed
    // clear of the other two when there isn't (a tall media group must never sit on the clock)
    Zone {
        id: zStart
        entries: f.zones.left
        base: 0
        x: f.v ? (f.width - width) / 2 : f.margin
        y: f.v ? f.margin : (f.height - height) / 2
    }
    Zone {
        id: zCenter
        entries: f.zones.center
        base: 2
        readonly property real lo: (f.v ? zStart.y + zStart.height : zStart.x + zStart.width) + f.gap * 2
        readonly property real hi: (f.v ? zEnd.y : zEnd.x) - f.gap * 2
        readonly property real len: f.v ? height : width
        readonly property real want: ((f.v ? f.height : f.width) - len) / 2
        readonly property real at: Math.max(lo, Math.min(want, hi - len))
        x: f.v ? (f.width - width) / 2 : at
        y: f.v ? at : (f.height - height) / 2
    }
    Zone {
        id: zEnd
        entries: f.zones.right
        base: 4
        x: f.v ? (f.width - width) / 2 : f.width - width - f.margin
        y: f.v ? f.height - height - f.margin : (f.height - height) / 2
    }
}
