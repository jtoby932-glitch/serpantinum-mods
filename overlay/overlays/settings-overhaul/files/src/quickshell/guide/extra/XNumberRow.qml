import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/guide"

// settings-overhaul: number row bound to a serp-settings key (writes 300 ms after the last click).
SettingsRow {
    id: row
    property var be
    property string key: ""
    property real fallback: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property int decimals: 0
    property string suffix: ""
    settingId: "x_" + key
    readonly property real current: Number(row.be.hv(row.key, row.fallback))
    Timer {
        id: commit
        interval: 300
        onTriggered: if (Math.abs(sel.value - row.current) > 0.00001) row.be.set(row.key, row.decimals > 0 ? sel.value : Math.round(sel.value))
    }
    NumberSelector {
        id: sel
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        implicitWidth: row.rootObj ? row.rootObj.s(130) : 130
        implicitHeight: row.rootObj ? row.rootObj.s(32) : 32
        from: row.from
        to: row.to
        stepSize: row.stepSize
        decimals: row.decimals
        suffix: row.suffix
        value: row.current
        baseColor: Qt.alpha(ThemeBackend.surface1, 0.55)
        accentColor: ThemeBackend.text
        buttonColor: Qt.alpha(ThemeBackend.surface2, 0.6)
        borderColor: "transparent"
        cornerRadius: (row.rootObj ? row.rootObj.s(32) : 32) / 2
        onValueChanged: commit.restart()
    }
}
