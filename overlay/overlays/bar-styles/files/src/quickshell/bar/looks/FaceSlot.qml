import QtQuick
import "../"
import "../../"

// bar-styles: one of Serpantinum's own bar modules (its real face, in the style picked for it in Settings > Bar,
// e.g. the Morph workspaces or the album-art media player), hosted inside a Claude bar design. The module is the
// very same BarModule the classic bar uses; only where it sits and what it sits on change.
Item {
    id: slot
    property var bar
    property string moduleId: ""
    property bool inset: true                   // a little thinner than the bar, to sit inside a container
    readonly property alias module: mod
    readonly property bool shown: mod.effectiveVisible
    readonly property bool vertical: slot.bar ? slot.bar.isVertical : false
    implicitWidth: slot.shown ? mod.width : 0
    implicitHeight: slot.shown ? mod.height : 0
    width: implicitWidth
    height: implicitHeight

    BarModule {
        id: mod
        x: 0
        y: 0
        orientation: slot.vertical ? "vertical" : "horizontal"
        moduleId: slot.moduleId
        barWindow: slot.bar
        isSolid: true
        distinctPills: false
        isGrouped: slot.inset
        moduleActive: slot.moduleId !== ""
        color: "transparent"
    }
}
