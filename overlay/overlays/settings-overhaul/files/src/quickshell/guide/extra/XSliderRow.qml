import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"

// settings-overhaul: thin slider bound to a serp-settings key; writes when the drag ends.
SettingsRow {
    id: row
    property var be
    property string key: ""
    property real fallback: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property var format: function(v) { return v.toFixed(2); }
    settingId: "x_" + key
    property real pending: Number(row.be.hv(row.key, row.fallback))
    Draggable {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        Layout.rightMargin: row.rootObj ? row.rootObj.s(8) : 8
        implicitWidth: row.rootObj ? row.rootObj.s(220) : 220
        implicitHeight: row.rootObj ? row.rootObj.s(16) : 16
        from: row.from
        to: row.to
        stepSize: row.stepSize
        defaultValue: row.fallback
        showValueBubble: true
        valueFormatter: row.format
        value: Number(row.be.hv(row.key, row.fallback))
        handleColor: ThemeBackend.text
        onMoved: function(val) { row.pending = val; }
        onDragFinished: row.be.set(row.key, Math.round(row.pending / row.stepSize) * row.stepSize)
    }
}
