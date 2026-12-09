import QtQuick

// Bento: a bento box. One big tile holds the clock, the date and a greeting; the items fill a grid of smaller
// tiles beside it, the chosen one filled with the accent. Tiles pop in one after another, the clock tile first.
Item {
    id: look
    property var hub
    property var theme
    readonly property int keyCols: cols

    readonly property int cols: hub.mode === "power" ? Math.max(1, Math.min(3, n)) : 4
    readonly property int n: hub.tileList.length
    readonly property int rows: Math.max(2, Math.ceil(n / cols))
    readonly property real cell: 118
    readonly property real gap: 12
    readonly property real clockW: 2 * cell + gap
    readonly property real gridW: cols * cell + (cols - 1) * gap
    readonly property real boxW: clockW + gap + gridW
    readonly property real boxH: rows * cell + (rows - 1) * gap

    enabled: hub.active
    visible: look.open > 0.01

    property real open: 0
    states: State { when: look.hub.active; PropertyChanges { target: look; open: 1 } }
    transitions: Transition { NumberAnimation { property: "open"; duration: look.hub.active ? look.hub.dur(420) : look.hub.dur(200); easing.type: look.hub.active ? Easing.OutCubic : Easing.InCubic } }
    property real pop: 1
    NumberAnimation { id: popAnim; target: look; property: "pop"; from: 0; to: 1; duration: look.hub.dur(600) }
    Connections { target: look.hub; function onPlayTiles() { popAnim.restart(); } }

    Item {
        id: box
        width: look.boxW; height: look.boxH
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -20
        Behavior on width { NumberAnimation { duration: look.hub.dur(260); easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: look.hub.dur(260); easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; anchors.margins: -look.gap }

        // the clock tile
        Rectangle {
            id: clockTile
            clip: true
            readonly property real k: Math.max(0, Math.min(1, look.pop * 2.2))
            width: look.clockW; height: box.height
            radius: 28
            opacity: look.open * k
            scale: 0.9 + 0.1 * k
            border.width: 1
            border.color: Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.35)
            HubSheen { on: look.hub.finish; radius: 28 }
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.tint(look.theme.surface, Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.3)) }
                GradientStop { position: 1; color: Qt.rgba(look.theme.bg.r, look.theme.bg.g, look.theme.bg.b, 0.96) }
            }
            Column {
                x: 24; y: 22
                spacing: 2
                Text {
                    text: look.hub.mode === "power" ? "Power" : look.greeting
                    font.family: look.theme.fontFamily; font.pixelSize: 14; font.weight: Font.DemiBold
                    color: look.theme.accent
                }
                Text {
                    id: clock
                    text: Qt.formatDateTime(new Date(), "hh:mm")
                    font.family: look.theme.fontFamily; font.pixelSize: 62; font.weight: Font.Black
                    color: look.theme.text
                }
            }
            Column {
                x: 24
                anchors.bottom: parent.bottom; anchors.bottomMargin: 22
                spacing: 0
                Text { text: Qt.formatDateTime(new Date(), "dddd"); font.family: look.theme.fontFamily; font.pixelSize: 20; font.weight: Font.Bold; color: look.theme.text }
                Text { text: Qt.formatDateTime(new Date(), "d MMMM yyyy"); font.family: look.theme.fontFamily; font.pixelSize: 14; color: look.theme.subtext }
            }
            // Serpantinum's mark, large and faint in the corner, turning slowly while the menu is open
            SerpLogo {
                width: 170; height: 170
                x: parent.width - width * 0.72; y: parent.height - height * 0.78
                tint: look.theme.accent
                opacity: 0.13
                RotationAnimation on rotation { from: 0; to: 360; duration: 90000; loops: Animation.Infinite; running: look.hub.active }
            }
            // the seconds as a row of twelve dots under the clock
            Row {
                x: 24
                y: 120
                spacing: 5
                Repeater {
                    model: 12
                    delegate: Rectangle {
                        required property int index
                        width: 5; height: 5; radius: 2.5
                        color: index <= Math.floor(look.sec / 5) ? look.theme.accent : Qt.rgba(look.theme.text.r, look.theme.text.g, look.theme.text.b, 0.15)
                    }
                }
            }
        }

        Repeater {
            model: look.hub.tileList
            delegate: Rectangle {
                id: tile
                required property var modelData
                required property int index
                readonly property bool selected: look.hub.sel === index
                readonly property bool confirming: look.hub.confirmIdx === index
                readonly property real k: Math.max(0, Math.min(1, look.pop * 2.2 - 0.15 - index * 0.08))
                x: look.clockW + look.gap + (index % look.cols) * (look.cell + look.gap)
                y: Math.floor(index / look.cols) * (look.cell + look.gap)
                width: look.cell; height: look.cell
                radius: 24
                opacity: look.open * k
                scale: (0.8 + 0.2 * k) * (mouse.pressed ? 0.94 : selected ? 1.04 : 1)
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                color: confirming ? look.theme.danger : selected ? look.theme.accent : look.theme.surface
                border.width: selected ? 0 : 1
                border.color: look.theme.border
                Behavior on color { ColorAnimation { duration: 160 } }
                HubSheen { on: look.hub.finish; radius: 24; wash: 0.04; strength: 0.8 }
                Text {
                    x: 16; y: 16
                    text: tile.modelData.icon || ""
                    font.family: look.theme.fontFamily; font.pixelSize: 34
                    color: tile.selected || tile.confirming ? look.theme.accentText : look.theme.accent
                }
                Text {
                    x: 16; width: parent.width - 28
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                    elide: Text.ElideRight
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
                    text: tile.confirming ? "Click again" : (tile.modelData.label || "")
                    font.family: look.theme.fontFamily; font.pixelSize: 14; font.weight: Font.Bold
                    color: tile.selected || tile.confirming ? look.theme.accentText : look.theme.text
                }
                Text {   // an arrow in the corner of the chosen one
                    visible: tile.selected
                    anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 14
                    text: "↗"
                    font.pixelSize: 16; font.weight: Font.Bold
                    color: look.theme.accentText
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: look.hub.hover(tile.index)
                    onPositionChanged: look.hub.hover(tile.index)
                    onClicked: look.hub.activate(tile.index)
                }
            }
        }
    }

    property int sec: 0
    readonly property string greeting: {
        const h = new Date().getHours();
        return h < 5 ? "Up late" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
    }
    Timer {
        interval: 1000; running: look.hub.active; repeat: true; triggeredOnStart: true
        onTriggered: { const t = new Date(); clock.text = Qt.formatDateTime(t, "hh:mm"); look.sec = t.getSeconds(); }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: box.y + box.height + 28
        opacity: 0.7 * look.open
        text: look.hub.mode === "power" ? look.hub.powerHint : look.hub.hint
        font.family: look.theme.fontFamily; font.pixelSize: 12
        color: look.theme.subtext
    }
}
