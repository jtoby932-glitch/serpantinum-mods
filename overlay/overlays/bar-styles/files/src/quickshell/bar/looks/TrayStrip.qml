import QtQuick
import "../../"

// bar-styles: system tray icons. Left click activates, right click opens the item's menu, middle click is the
// app's secondary action.
Grid {
    id: t
    property var d
    property bool vertical: d ? d.vertical : false
    property real cell: Math.round(Scaler.s(28))
    property real iconSize: Math.round(Scaler.s(17))
    columns: t.vertical ? 1 : 100
    spacing: 0
    Repeater {
        model: t.d ? t.d.trayItems : []
        delegate: Item {
            id: ti
            required property var modelData
            width: t.cell; height: t.cell
            Rectangle { anchors.fill: parent; anchors.margins: Math.round(Scaler.s(2)); radius: width / 2; color: tm.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.16) : "transparent" }
            Image {
                anchors.centerIn: parent
                width: t.iconSize; height: t.iconSize
                sourceSize: Qt.size(t.iconSize * 2, t.iconSize * 2)
                source: ti.modelData.icon || ""
                smooth: true
                scale: tm.containsMouse ? 1.12 : 1
                Behavior on scale { NumberAnimation { duration: 140 } }
            }
            MouseArea {
                id: tm
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: m => t.d.trayClick(ti.modelData, ti, m.button)
            }
        }
    }
}
