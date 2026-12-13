import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import "../"

// network-panel: a plain list for Bluetooth (look.bt_view=list, the default). Connected devices on top with
// battery and a Disconnect button, then paired devices, then new ones nearby. look.bt_view=radar brings back
// the original orbit picture. Connect, pair and disconnect go through the popup's own functions, so the busy
// and failed states match the radar view.
Item {
    id: bl
    required property var window
    readonly property var w: window
    anchors.fill: parent
    anchors.margins: w.s(22)
    anchors.bottomMargin: w.s(78)
    z: 50

    readonly property bool on: w.btPower === "on"
    readonly property bool scanning: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.discovering : false
    readonly property var connected: w.btConnected || []
    readonly property var others: (w.btList || []).filter(d => d && d.mac && d.mac !== "action_settings" && !d.isInfoNode)
    readonly property var paired: sorted(others.filter(d => d.action === "Connect"))
    readonly property var nearby: sorted(others.filter(d => d.action === "Pair"))

    opacity: w.easeOut(w.animWin(w.introState, 0.1, 0.45))

    // same cleanup as the radar labels: "Govee_H6046_6E51" -> "Govee H6046"; a bare address -> "Unnamed device"
    function cleanName(n) {
        let s = String(n || "").trim();
        if (s === "" || /^[0-9A-Fa-f:_-]{10,}$/.test(s) || /^[A-Za-z]?[0-9A-Fa-f]{12,}$/.test(s)) return "Unnamed device";
        return s.replace(/[_]+/g, " ").replace(/\s+[0-9A-Fa-f]{4}$/, "").replace(/\s{2,}/g, " ").trim();
    }
    // named devices first, alphabetically; unnamed ones last
    function sorted(l) {
        return l.slice().sort((a, b) => {
            let na = cleanName(a.name), nb = cleanName(b.name);
            let ua = na === "Unnamed device", ub = nb === "Unnamed device";
            return ua !== ub ? (ua ? 1 : -1) : na.localeCompare(nb);
        });
    }
    function glyph(d) {
        let i = String(d.icon || ""), n = String(d.name || "").toLowerCase();
        if (i === "🎧") return "󰋋";
        if (i === "📻") return "󰓃";
        if (i === "📱") return "󰏲";
        if (i === "⌨️") return "󰌌";
        if (i === "🎮") return "󰊴";
        if (i === "󰍽") return "󰍽";
        if (n.indexOf("tv") >= 0) return "󰔂";
        if (n.indexOf("watch") >= 0) return "󰖉";
        return "󰂯";
    }
    function busy(id) { return !!w.busyTasks[id] || w.connectingId === id; }
    function disconnect(mac) {
        let dd = w.disconnectingDevices; dd[mac] = true; w.disconnectingDevices = Object.assign({}, dd);
        w.busyTimeoutTimer.restart();
        let l = w.getBtDevicesList();
        for (let i = 0; i < l.length; i++) if (l[i] && l[i].address === mac) { l[i].disconnect(); break; }
    }

    // header
    RowLayout {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: w.s(12)
        Rectangle {
            Layout.preferredWidth: w.s(44); Layout.preferredHeight: w.s(44); radius: w.s(14)
            color: bl.on ? Qt.alpha(w.btAccent, 0.18) : Qt.alpha(ThemeBackend.text, 0.06)
            Text { anchors.centerIn: parent; text: bl.on ? "󰂯" : "󰂲"; font.family: ThemeBackend.iconFont; font.pixelSize: w.s(22); color: bl.on ? w.btAccent : ThemeBackend.overlay1 }
        }
        ColumnLayout {
            Layout.fillWidth: true; spacing: w.s(1)
            Text { text: "Bluetooth"; font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(18); font.weight: Font.Bold; color: ThemeBackend.text }
            Text {
                text: !bl.on ? "Off. Use the power button below to turn it on"
                    : bl.connected.length ? (bl.connected.length === 1 ? "Connected to " + bl.cleanName(bl.connected[0].name) : bl.connected.length + " devices connected")
                    : "On, nothing connected"
                font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(12); color: ThemeBackend.subtext0
                elide: Text.ElideRight; Layout.fillWidth: true
            }
        }
        Rectangle {
            visible: bl.on
            Layout.preferredHeight: w.s(32); Layout.preferredWidth: scanRow.implicitWidth + w.s(24); radius: w.s(16)
            color: scanMa.containsMouse ? Qt.alpha(ThemeBackend.text, 0.12) : Qt.alpha(ThemeBackend.text, 0.06)
            Behavior on color { ColorAnimation { duration: 120 } }
            Row {
                id: scanRow; anchors.centerIn: parent; spacing: w.s(6)
                Text {
                    id: scanIcon
                    text: "󰑐"; font.family: ThemeBackend.iconFont; font.pixelSize: w.s(14); color: bl.scanning ? w.btAccent : ThemeBackend.subtext0
                    anchors.verticalCenter: parent.verticalCenter
                    RotationAnimation on rotation { running: bl.scanning && bl.visible; from: 0; to: 360; duration: 1400; loops: Animation.Infinite }
                    onRotationChanged: if (!bl.scanning && rotation !== 0) rotation = 0
                }
                Text { text: bl.scanning ? "Searching" : "Search"; font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(12); color: ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { id: scanMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bl.scanning ? w.stopBtScan() : w.startBtScan() }
        }
    }

    // off state
    Column {
        visible: !bl.on
        anchors.centerIn: parent
        spacing: w.s(10)
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "󰂲"; font.family: ThemeBackend.iconFont; font.pixelSize: w.s(54); color: ThemeBackend.surface2 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Bluetooth is off"; font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(15); font.weight: Font.DemiBold; color: ThemeBackend.subtext0 }
    }

    Flickable {
        id: fl
        visible: bl.on
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; topMargin: w.s(16) }
        clip: true
        contentHeight: col.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: fl.width
            spacing: w.s(6)

            Repeater {
                model: [
                    { title: "Connected", items: bl.connected, kind: "on" },
                    { title: "Paired", items: bl.paired, kind: "paired" },
                    { title: "Nearby", items: bl.nearby, kind: "new" }
                ]
                delegate: Column {
                    id: sec
                    required property var modelData
                    width: col.width
                    spacing: w.s(6)
                    visible: modelData.items.length > 0
                    Text {
                        text: sec.modelData.title.toUpperCase() + "  ·  " + sec.modelData.items.length
                        font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(11); font.weight: Font.Bold; font.letterSpacing: w.s(1)
                        color: ThemeBackend.overlay1
                        topPadding: w.s(6); bottomPadding: w.s(2); leftPadding: w.s(4)
                    }
                    Repeater {
                        model: sec.modelData.items
                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            readonly property bool isOn: sec.modelData.kind === "on"
                            readonly property bool isBusy: bl.busy(modelData.id) || !!w.disconnectingDevices[modelData.id]
                            readonly property bool failed: w.failedId === modelData.id
                            width: sec.width
                            height: w.s(58)
                            radius: w.s(14)
                            color: isOn ? Qt.alpha(w.btAccent, rowMa.containsMouse ? 0.2 : 0.14)
                                        : Qt.alpha(ThemeBackend.text, rowMa.containsMouse ? 0.09 : 0.045)
                            border.width: isOn ? 1 : 0
                            border.color: Qt.alpha(w.btAccent, 0.35)
                            Behavior on color { ColorAnimation { duration: 120 } }

                            MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: w.s(10); anchors.rightMargin: w.s(10)
                                spacing: w.s(12)
                                Rectangle {
                                    Layout.preferredWidth: w.s(38); Layout.preferredHeight: w.s(38); radius: w.s(12)
                                    color: row.isOn ? w.btAccent : Qt.alpha(ThemeBackend.text, 0.08)
                                    Text { anchors.centerIn: parent; text: bl.glyph(row.modelData); font.family: ThemeBackend.iconFont; font.pixelSize: w.s(19); color: row.isOn ? ThemeBackend.crust : ThemeBackend.subtext1 }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: w.s(2)
                                    Text { Layout.fillWidth: true; text: bl.cleanName(row.modelData.name); elide: Text.ElideRight; font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(14); font.weight: Font.DemiBold; color: ThemeBackend.text }
                                    Text {
                                        Layout.fillWidth: true; elide: Text.ElideRight
                                        font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(11)
                                        color: row.failed ? ThemeBackend.red : ThemeBackend.subtext0
                                        text: row.failed ? "Couldn't connect. Try again"
                                            : w.disconnectingDevices[row.modelData.id] ? "Disconnecting…"
                                            : bl.busy(row.modelData.id) ? (sec.modelData.kind === "new" ? "Pairing…" : "Connecting…")
                                            : row.isOn ? (row.modelData.profile && row.modelData.profile !== "Connected" ? "Connected · " + row.modelData.profile : "Connected")
                                            : sec.modelData.kind === "paired" ? "Paired" : "Not paired yet"
                                    }
                                }
                                Rectangle {
                                    visible: row.isOn && Number(row.modelData.battery) > 0
                                    Layout.preferredHeight: w.s(24); Layout.preferredWidth: batT.implicitWidth + w.s(16); radius: w.s(12)
                                    color: Qt.alpha(ThemeBackend.text, 0.08)
                                    Text {
                                        id: batT; anchors.centerIn: parent
                                        readonly property int b: Number(row.modelData.battery)
                                        text: (b > 80 ? "󰁹" : b > 50 ? "󰂀" : b > 20 ? "󰁽" : "󰁺") + " " + b + "%"
                                        font.family: ThemeBackend.iconFont; font.pixelSize: w.s(11)
                                        color: b <= 20 ? ThemeBackend.red : ThemeBackend.subtext1
                                    }
                                }
                                Rectangle {
                                    id: act
                                    Layout.preferredHeight: w.s(32); Layout.preferredWidth: Math.max(w.s(96), actT.implicitWidth + w.s(26)); radius: w.s(16)
                                    opacity: row.isBusy ? 0.55 : 1
                                    color: row.isOn ? (actMa.containsMouse ? Qt.alpha(ThemeBackend.red, 0.25) : Qt.alpha(ThemeBackend.text, 0.08))
                                                    : (actMa.containsMouse ? Qt.lighter(w.btAccent, 1.12) : w.btAccent)
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Text {
                                        id: actT; anchors.centerIn: parent
                                        text: row.isBusy ? "…" : row.isOn ? "Disconnect" : sec.modelData.kind === "new" ? "Pair" : "Connect"
                                        font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(12); font.weight: Font.DemiBold
                                        color: row.isOn ? (actMa.containsMouse ? ThemeBackend.red : ThemeBackend.text) : ThemeBackend.crust
                                    }
                                    MouseArea {
                                        id: actMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        enabled: !row.isBusy
                                        onClicked: row.isOn ? bl.disconnect(row.modelData.mac) : w.connectDevice("bt", row.modelData.id, row.modelData.mac, "")
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                visible: bl.connected.length + bl.paired.length + bl.nearby.length === 0
                width: col.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: w.s(60)
                text: bl.scanning ? "Looking for devices…" : "No devices yet. Press Search, and put your device in pairing mode"
                wrapMode: Text.WordWrap
                font.family: ThemeBackend.fontFamily; font.pixelSize: w.s(13); color: ThemeBackend.subtext0
            }
        }
    }
}
