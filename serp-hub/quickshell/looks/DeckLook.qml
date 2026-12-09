import QtQuick

// Deck: the items are big cards in a fanned deck. The chosen card stands in the middle, full size and facing you,
// with its neighbours turned away on either side, smaller and dimmer the further they are. Left and right (or the
// wheel) slide the deck; the clock and date sit above it. Opening deals the cards in from the middle.
Item {
    id: look
    property var hub
    property var theme
    readonly property int keyCols: 99

    readonly property real cardW: 190
    readonly property real cardH: 236
    readonly property real step: 150
    readonly property int n: hub.tileList.length

    enabled: hub.active
    visible: look.open > 0.01

    property real open: 0
    states: State { when: look.hub.active; PropertyChanges { target: look; open: 1 } }
    transitions: Transition { NumberAnimation { property: "open"; duration: look.hub.active ? look.hub.dur(480) : look.hub.dur(220); easing.type: look.hub.active ? Easing.OutCubic : Easing.InCubic } }
    property real deal: 1
    NumberAnimation { id: dealAnim; target: look; property: "deal"; from: 0; to: 1; duration: look.hub.dur(650); easing.type: Easing.OutCubic }
    Connections { target: look.hub; function onPlayTiles() { dealAnim.restart(); } }

    // where the deck is centred, eased toward the chosen card
    // the deck is a loop: cards sit on both sides of the chosen one, and stepping past the last card
    // carries on to the first instead of sweeping back across the whole deck. `centre` is unbounded and
    // only ever moves by the shortest way round.
    property real centre: 0
    property int lastSel: 0
    Behavior on centre { enabled: !look.centreBehaviorOff; NumberAnimation { duration: look.hub.dur(340); easing.type: Easing.OutCubic } }
    Connections {
        target: look.hub
        function onSelChanged() {
            const n = look.n;
            if (n <= 0) return;
            let d = ((look.hub.sel - look.lastSel) % n + n) % n;
            if (d > n / 2) d -= n;
            look.lastSel = look.hub.sel;
            look.centre += d;
        }
        function onPlayTiles() { look.lastSel = look.hub.sel; look.centreNow(look.hub.sel); }
    }
    function centreNow(v) { centreBehaviorOff = true; look.centre = v; centreBehaviorOff = false; }
    property bool centreBehaviorOff: false
    function wrapD(x) { const n = look.n; if (n <= 0) return x; let w = ((x % n) + n) % n; return w >= n / 2 ? w - n : w; }

    // a soft pool of the accent behind the chosen card
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: deckRow.y + look.cardH / 2 - height / 2
        width: 520; height: 520; radius: 260
        opacity: 0.5 * look.open
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.12) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: deckRow.y - height - 56 - 24 * (1 - look.open)
        opacity: look.open
        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(new Date(), "hh:mm")
            font.family: look.theme.fontFamily; font.pixelSize: 96; font.weight: Font.Bold
            color: look.theme.text
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: look.hub.mode === "power" ? "POWER" : Qt.formatDateTime(new Date(), "dddd d MMMM").toUpperCase()
            font.family: look.theme.fontFamily; font.pixelSize: 14; font.letterSpacing: 5; font.weight: Font.DemiBold
            color: look.theme.accent
        }
        Timer { interval: 1000; running: look.hub.active; repeat: true; triggeredOnStart: true; onTriggered: clock.text = Qt.formatDateTime(new Date(), "hh:mm") }
    }

    Item {
        id: deckRow
        width: parent.width; height: look.cardH
        y: parent.height * 0.5 - look.cardH * 0.35
        MouseArea {   // the wheel slides the deck; clicks between cards don't close the menu
            anchors.fill: parent
            onWheel: w => {
                const n = look.n;
                if (n === 0) return;
                look.hub.pointerLive = true;
                look.hub.sel = (look.hub.sel + (w.angleDelta.y < 0 || w.angleDelta.x < 0 ? 1 : -1) + n) % n;
            }
        }

        Repeater {
            model: look.hub.tileList
            delegate: Item {
                id: card
                required property var modelData
                required property int index
                readonly property real d: look.wrapD(index - look.centre)
                readonly property real ad: Math.min(Math.abs(d), 4)
                readonly property bool selected: look.hub.sel === index
                readonly property bool confirming: look.hub.confirmIdx === index
                readonly property real k: Math.max(0, Math.min(1, look.deal * 1.5 - ad * 0.12))
                width: look.cardW; height: look.cardH
                // the further from the middle, the closer together the cards sit
                readonly property real off: Math.sign(d) * (Math.min(Math.abs(d), 1) * look.step + Math.max(0, Math.abs(d) - 1) * look.step * 0.62)
                x: deckRow.width / 2 - width / 2 + off * k
                z: 100 - ad * 10
                scale: (1 - ad * 0.11) * (mouse.pressed ? 0.95 : 1)
                // fades out before it wraps to the other side, so no card visibly jumps across
                opacity: look.open * k * Math.max(0, 1 - ad * 0.2) * Math.max(0, Math.min(1, look.n / 2 - Math.abs(d)))
                visible: Math.abs(d) < 5.5
                transform: Rotation {
                    origin.x: card.width / 2; origin.y: card.height / 2
                    axis { x: 0; y: 1; z: 0 }
                    angle: Math.max(-38, Math.min(38, -card.d * 30))
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 26
                    color: card.confirming ? Qt.tint(look.theme.surface, Qt.rgba(look.theme.danger.r, look.theme.danger.g, look.theme.danger.b, 0.3)) : look.theme.surface
                    border.width: card.selected ? 2 : 1
                    border.color: card.confirming ? look.theme.danger : card.selected ? look.theme.accent : look.theme.border
                    Behavior on border.color { ColorAnimation { duration: 160 } }
                    HubSheen { on: look.hub.finish; radius: 26; strength: 0.9 }
                    gradient: Gradient {
                        GradientStop { position: 0; color: card.selected ? Qt.tint(look.theme.surfaceHi, Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, card.confirming ? 0 : 0.22)) : look.theme.surfaceHi }
                        GradientStop { position: 1; color: look.theme.bg }
                    }
                    // the icon in a lit disc
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 46
                        width: 92; height: 92; radius: 46
                        color: card.confirming ? Qt.rgba(look.theme.danger.r, look.theme.danger.g, look.theme.danger.b, 0.2)
                             : card.selected ? look.theme.accent : Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.12)
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Text {
                            anchors.centerIn: parent
                            text: card.modelData.icon || ""
                            font.family: look.theme.fontFamily; font.pixelSize: 40
                            color: card.confirming ? look.theme.danger : card.selected ? look.theme.accentText : look.theme.text
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 160
                        width: parent.width - 24
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
                        text: card.confirming ? "Click again" : (card.modelData.label || "")
                        font.family: look.theme.fontFamily; font.pixelSize: 17; font.weight: Font.Bold
                        color: card.confirming ? look.theme.danger : look.theme.text
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 188
                        visible: card.selected
                        text: card.confirming ? "to confirm" : "Enter"
                        font.family: look.theme.fontFamily; font.pixelSize: 11; font.letterSpacing: 2
                        color: look.theme.subtext
                    }
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // hovering a side card doesn't swing the deck (that would chase the pointer); click it to bring
                    // it to the middle, click the middle one to open it
                    onClicked: {
                        if (look.hub.sel === card.index) look.hub.activate(card.index);
                        else { look.hub.pointerLive = true; look.hub.sel = card.index; }
                    }
                }
            }
        }
    }

    // where you are in the deck
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: deckRow.y + look.cardH + 30
        spacing: 7
        opacity: look.open
        Repeater {
            model: look.n
            delegate: Rectangle {
                required property int index
                width: index === look.hub.sel ? 18 : 6; height: 6; radius: 3
                color: index === look.hub.sel ? look.theme.accent : Qt.rgba(look.theme.text.r, look.theme.text.g, look.theme.text.b, 0.3)
                Behavior on width { NumberAnimation { duration: 180 } }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: deckRow.y + look.cardH + 58
        opacity: 0.7 * look.open
        text: look.hub.mode === "power" ? look.hub.powerHint : look.hub.hint
        font.family: look.theme.fontFamily; font.pixelSize: 12
        color: look.theme.subtext
    }
}
