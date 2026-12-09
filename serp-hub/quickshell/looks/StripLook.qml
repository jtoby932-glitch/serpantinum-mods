import QtQuick

// Strip: a big, thin clock and one glass shelf of icons underneath. The chosen icon rises and swells (its
// neighbours lift a little), with its name floating above it. Opening drops the clock in and lifts the icons
// onto the shelf one after another.
Item {
    id: look
    property var hub
    property var theme
    readonly property int keyCols: 99            // one row: up/down step through it like left/right

    readonly property real cell: 92
    readonly property real gap: 10
    readonly property int n: hub.tileList.length

    enabled: hub.active
    visible: look.open > 0.01

    property real open: 0
    states: State { when: look.hub.active; PropertyChanges { target: look; open: 1 } }
    transitions: Transition { NumberAnimation { property: "open"; duration: look.hub.active ? look.hub.dur(520) : look.hub.dur(240); easing.type: look.hub.active ? Easing.OutCubic : Easing.InCubic } }
    property real rise: 1
    NumberAnimation { id: riseAnim; target: look; property: "rise"; from: 0; to: 1; duration: look.hub.dur(700) }
    Connections { target: look.hub; function onPlayTiles() { riseAnim.restart(); } }

    // the clock
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: shelf.y - height - 70 - 30 * (1 - look.open)
        opacity: look.open
        spacing: 0
        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(new Date(), "hh:mm")
            font.family: look.theme.fontFamily; font.pixelSize: 132; font.weight: Font.Light
            color: look.theme.text
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: look.hub.mode === "power" ? "Power" : Qt.formatDateTime(new Date(), "dddd, d MMMM").toUpperCase()
            font.family: look.theme.fontFamily; font.pixelSize: 15; font.letterSpacing: 4
            color: look.theme.accent
        }
        Timer { interval: 1000; running: look.hub.active; repeat: true; triggeredOnStart: true; onTriggered: clock.text = Qt.formatDateTime(new Date(), "hh:mm") }
    }

    // the shelf
    Rectangle {
        id: shelf
        // room for the magnified tile and its neighbours, which make way for it
        width: look.n * (look.cell + look.gap) + look.gap + 24 + look.cell * (0.22 + 0.14)
        height: look.cell + 36
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.56
        radius: 30
        opacity: look.open
        scale: 0.9 + 0.1 * look.open
        color: Qt.rgba(look.theme.bg.r, look.theme.bg.g, look.theme.bg.b, 0.9)
        border.width: 1
        border.color: Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.35)
        HubSheen { on: look.hub.finish; radius: 30; wash: 0.03 }
        Behavior on width { NumberAnimation { duration: look.hub.dur(280); easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent }
        // a sheen along the top edge
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 1
            height: parent.height / 2; radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.06) }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    function spreadOf(i) {
        const d = Math.abs(i - look.hub.sel);
        return d === 0 ? 0 : Math.sign(i - look.hub.sel) * look.cell * (d === 1 ? 0.145 : 0.18);
    }
    Repeater {
        model: look.hub.tileList
        delegate: Item {
            id: ic
            required property var modelData
            required property int index
            readonly property bool selected: look.hub.sel === index
            readonly property bool confirming: look.hub.confirmIdx === index
            readonly property int dist: Math.abs(index - look.hub.sel)
            property real lift: selected ? 12 : (dist === 1 ? 4 : 0)
            // neighbours make way for the magnified tile instead of being covered by it
            property real spread: look.spreadOf(index) - (look.spreadOf(0) + look.spreadOf(look.n - 1)) / 2
            Behavior on spread { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            property real mag: selected ? 1.22 : (dist === 1 ? 1.07 : 1)
            readonly property real k: Math.max(0, Math.min(1, look.rise * 1.6 - index * 0.05))
            width: look.cell; height: look.cell
            x: shelf.x + 12 + look.gap + index * (look.cell + look.gap) + (shelf.width - (look.n * (look.cell + look.gap) + look.gap + 24)) / 2 + spread
            y: shelf.y + 18 - lift + 60 * (1 - ic.k)
            z: selected ? 5 : 1
            opacity: look.open * ic.k
            scale: mag * (mouse.pressed ? 0.92 : 1)
            transformOrigin: Item.Center
            Behavior on lift { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
            Behavior on mag { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }

            Rectangle {
                anchors.fill: parent
                radius: 24
                color: ic.confirming ? Qt.rgba(look.theme.danger.r, look.theme.danger.g, look.theme.danger.b, 0.3)
                     : ic.selected ? look.theme.surfaceHi : look.theme.surface
                border.width: ic.selected || ic.confirming ? 2 : 0
                border.color: ic.confirming ? look.theme.danger : look.theme.accent
                Behavior on color { ColorAnimation { duration: 160 } }
            }
            Text {
                anchors.centerIn: parent
                text: ic.modelData.icon || "\uf128"
                font.family: look.theme.fontFamily; font.pixelSize: 32
                color: ic.confirming ? look.theme.danger : ic.selected ? look.theme.accent : look.theme.text
            }
            // name above the chosen one
            Rectangle {
                visible: ic.selected
                anchors.horizontalCenter: parent.horizontalCenter
                y: -height - 14
                width: lbl.implicitWidth + 22; height: 28; radius: 14
                color: ic.confirming ? look.theme.danger : look.theme.accent
                Text {
                    id: lbl
                    anchors.centerIn: parent
                    text: ic.confirming ? "Click again" : (ic.modelData.label || "")
                    font.family: look.theme.fontFamily; font.pixelSize: 12; font.weight: Font.Bold
                    color: look.theme.accentText
                }
            }
            // a dot on the shelf under the chosen one
            Rectangle {
                visible: ic.selected
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height + 10 + ic.lift
                width: 6; height: 6; radius: 3
                color: look.theme.accent
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: look.hub.hover(ic.index)
                onPositionChanged: look.hub.hover(ic.index)
                onClicked: look.hub.activate(ic.index)
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: shelf.y + shelf.height + 34
        opacity: 0.7 * look.open
        text: look.hub.mode === "power" ? look.hub.powerHint : look.hub.hint
        font.family: look.theme.fontFamily; font.pixelSize: 12
        color: look.theme.subtext
    }
}
