import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"

// settings-overhaul: dropdown row. Set onPicked to act on a choice; values[i] belongs to labels[i].
SettingsRow {
    id: row
    property var labels: []
    property var values: []
    property var current
    property real controlWidth: 0
    signal picked(var value)
    function idx() {
        for (let i = 0; i < row.values.length; i++) if (String(row.values[i]) === String(row.current)) return i;
        return -1;
    }
    Dropdown {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        implicitWidth: row.controlWidth > 0 ? row.controlWidth : (row.rootObj ? row.rootObj.s(220) : 220)
        implicitHeight: row.rootObj ? row.rootObj.s(32) : 32
        options: row.labels
        currentIndex: row.idx()
        placeholderText: row.current !== undefined && String(row.current) !== "" ? String(row.current) : "Choose"
        accentColor: ThemeBackend.text
        baseColor: Qt.alpha(ThemeBackend.surface1, 0.55)
        hoverColor: Qt.alpha(ThemeBackend.surface2, 0.6)
        dropdownColor: ThemeBackend.surface0
        borderColor: "transparent"
        activeTextColor: ThemeBackend.crust
        cornerRadius: (row.rootObj ? row.rootObj.s(32) : 32) / 2
        fontPixelSize: row.rootObj ? row.rootObj.s(11) : 11
        onSelected: function(index, value) {
            if (index >= 0 && index < row.values.length && String(row.values[index]) !== String(row.current)) row.picked(row.values[index]);
        }
    }
}
