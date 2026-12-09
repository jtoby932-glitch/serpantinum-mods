import QtQuick
import QtQuick.Shapes

// Ring: the items sit on a circle around a disc with the clock. A lit arc glides round to the chosen item and
// its name shows in the middle. Opening throws the items out from the centre; closing pulls them back in.
Item {
    id: look
    property var hub
    property var theme
    readonly property int keyCols: 1

    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real ringR: 250
    readonly property real itemD: 92
    readonly property int n: Math.max(1, hub.tileList.length)

    enabled: hub.active
    visible: look.open > 0.01

    // 0..1: how far the ring has opened
    property real open: 0
    states: State { when: look.hub.active; PropertyChanges { target: look; open: 1 } }
    transitions: [
        Transition { to: "*"; NumberAnimation { property: "open"; duration: look.hub.active ? look.hub.dur(560) : look.hub.dur(260); easing.type: look.hub.active ? Easing.OutCubic : Easing.InCubic } }
    ]
    // replay the throw-out when the item list changes (power page and back)
    property real spread: 1
    NumberAnimation { id: spreadAnim; target: look; property: "spread"; from: 0; to: 1; duration: look.hub.dur(520); easing.type: Easing.OutBack; easing.overshoot: 1.2 }
    Connections { target: look.hub; function onPlayTiles() { spreadAnim.restart(); } }

    function angleOf(i) { return -90 + i * 360 / look.n; }
    property real selAngle: -90
    Behavior on selAngle { NumberAnimation { duration: look.hub.dur(320); easing.type: Easing.OutCubic } }
    function aim() {
        let target = look.angleOf(look.hub.sel);
        let d = ((target - look.selAngle) % 360 + 540) % 360 - 180;     // shortest way round
        look.selAngle = look.selAngle + d;
    }
    Connections {
        target: look.hub
        function onSelChanged() { look.aim(); }
        function onTileListChanged() { look.aim(); }
    }

    // the faint track and the lit arc
    Shape {
        anchors.fill: parent
        opacity: look.open
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.rgba(look.theme.border.r, look.theme.border.g, look.theme.border.b, 0.8)
            strokeWidth: 2
            fillColor: "transparent"
            PathAngleArc { centerX: look.cx; centerY: look.cy; radiusX: look.ringR * look.open; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: look.theme.accent
            strokeWidth: 5
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            PathAngleArc { centerX: look.cx; centerY: look.cy; radiusX: look.ringR * look.open; radiusY: radiusX; startAngle: look.selAngle - 330 / look.n / 2; sweepAngle: 330 / look.n }
        }
    }

    // centre disc
    Rectangle {
        id: disc
        width: 230; height: width; radius: width / 2
        x: look.cx - width / 2; y: look.cy - height / 2
        scale: 0.6 + 0.4 * look.open
        opacity: look.open
        color: Qt.rgba(look.theme.bg.r, look.theme.bg.g, look.theme.bg.b, 0.95)
        border.width: 2
        border.color: Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.55)
        MouseArea { anchors.fill: parent }
        HubSheen { on: look.hub.finish; radius: disc.radius; lit: false; wash: 0.05 }
        // Serpantinum's mark behind the clock; it turns with the lit arc as the selection goes round
        SerpLogo {
            anchors.centerIn: parent
            width: parent.width * 0.78; height: width
            tint: look.theme.accent
            opacity: 0.1
            rotation: look.selAngle + 90
        }
        Column {
            anchors.centerIn: parent
            spacing: 4
            Text {
                id: clock
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(new Date(), "hh:mm")
                font.family: look.theme.fontFamily; font.pixelSize: 44; font.weight: Font.Bold
                color: look.theme.text
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: look.hub.mode === "power" ? "Power" : Qt.formatDateTime(new Date(), "ddd d MMM")
                font.family: look.theme.fontFamily; font.pixelSize: 13
                color: look.theme.subtext
            }
            Item { width: 1; height: 8 }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                readonly property var cur: look.hub.tileList[look.hub.sel]
                readonly property bool conf: look.hub.confirmIdx === look.hub.sel
                width: selName.implicitWidth + 26; height: 30; radius: 15
                color: conf ? look.theme.danger : look.theme.accent
                Text {
                    id: selName
                    anchors.centerIn: parent
                    text: parent.conf ? "Click again" : (parent.cur ? parent.cur.label : "")
                    font.family: look.theme.fontFamily; font.pixelSize: 13; font.weight: Font.Bold
                    color: look.theme.accentText
                }
            }
        }
        Timer { interval: 1000; running: look.hub.active; repeat: true; triggeredOnStart: true; onTriggered: clock.text = Qt.formatDateTime(new Date(), "hh:mm") }
    }

    Repeater {
        model: look.hub.tileList
        delegate: Item {
            id: it
            required property var modelData
            required property int index
            readonly property bool selected: look.hub.sel === index
            readonly property bool confirming: look.hub.confirmIdx === index
            // each item leaves the centre a little after the one before
            readonly property real k: Math.max(0, Math.min(1, look.open * 1.4 - index * 0.04)) * look.spread
            readonly property real a: (look.angleOf(index) - 30 * (1 - it.k)) * Math.PI / 180
            readonly property real r: look.ringR * it.k
            width: look.itemD; height: look.itemD
            x: look.cx + Math.cos(it.a) * it.r - width / 2
            y: look.cy + Math.sin(it.a) * it.r - height / 2
            opacity: Math.min(1, it.k * 1.3)
            scale: (0.4 + 0.6 * it.k) * (mouse.pressed ? 0.92 : (it.selected ? 1.16 : 1))
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: it.confirming ? Qt.rgba(look.theme.danger.r, look.theme.danger.g, look.theme.danger.b, 0.3)
                     : it.selected ? look.theme.surfaceHi : Qt.rgba(look.theme.surface.r, look.theme.surface.g, look.theme.surface.b, 0.96)
                border.width: it.selected || it.confirming ? 3 : 1
                border.color: it.confirming ? look.theme.danger : it.selected ? look.theme.accent : look.theme.border
                Behavior on color { ColorAnimation { duration: 160 } }
            }
            Text {
                anchors.centerIn: parent
                text: it.modelData.icon || "\uf128"
                font.family: look.theme.fontFamily; font.pixelSize: 30
                color: it.confirming ? look.theme.danger : it.selected ? look.theme.accent : look.theme.text
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: look.hub.hover(it.index)
                onPositionChanged: look.hub.hover(it.index)
                onClicked: look.hub.activate(it.index)
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: look.cy + look.ringR + look.itemD / 2 + 36
        opacity: 0.7 * look.open
        text: look.hub.mode === "power" ? look.hub.powerHint : look.hub.hint
        font.family: look.theme.fontFamily; font.pixelSize: 12
        color: look.theme.subtext
    }
}
