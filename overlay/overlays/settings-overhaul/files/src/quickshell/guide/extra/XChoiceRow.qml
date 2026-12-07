import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"

// settings-overhaul: segmented choice bound to a serp-settings key. labels[i] shows values[i].
SettingsRow {
    id: row
    property var be
    property string key: ""
    property var fallback
    property var labels: []
    property var values: []
    property real controlWidth: 0
    settingId: "x_" + key
    function idx() {
        let v = row.be.hv(row.key, row.fallback);
        for (let i = 0; i < row.values.length; i++) if (String(row.values[i]) === String(v)) return i;
        return -1;
    }
    Switch {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        implicitWidth: row.controlWidth > 0 ? row.controlWidth : (row.rootObj ? row.rootObj.s(86) : 86) * row.labels.length
        implicitHeight: row.rootObj ? row.rootObj.s(32) : 32
        options: row.labels
        currentIndex: row.idx()
        onValueChanged: function(index, value) {
            if (index >= 0 && index < row.values.length && String(row.values[index]) !== String(row.be.hv(row.key, row.fallback)))
                row.be.set(row.key, row.values[index]);
        }
    }
}
