import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"

// settings-overhaul: on/off row bound to a serp-settings key.
SettingsRow {
    id: row
    property var be
    property string key: ""
    property bool fallback: false
    settingId: "x_" + key
    Toggle {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        checked: !!row.be.hv(row.key, row.fallback)
        onToggled: function(c) { row.be.set(row.key, c); }
    }
}
