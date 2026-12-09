import QtQuick

// Sidebar: a tall glass panel slides in from the left edge with the clock and a greeting on top and the items
// as a list. A lit bar glides to the chosen row; the rows slide in after the panel, one after another.
Item {
    id: look
    property var hub
    property var theme
    readonly property int keyCols: 1

    // rows grow to use the panel's height (between 54 and 68 px), so a short list doesn't leave a hole
    readonly property real rowH: Math.max(54, Math.min(68, (look.height - 24 - 230 - 92 - 110) / Math.max(1, look.hub.tileList.length)))
    readonly property real panelW: 380

    enabled: hub.active
    visible: look.open > 0.01

    property real open: 0
    states: State { when: look.hub.active; PropertyChanges { target: look; open: 1 } }
    transitions: Transition { NumberAnimation { property: "open"; duration: look.hub.active ? look.hub.dur(460) : look.hub.dur(240); easing.type: look.hub.active ? Easing.OutCubic : Easing.InCubic } }
    property real cascade: 1
    NumberAnimation { id: casAnim; target: look; property: "cascade"; from: 0; to: 1; duration: look.hub.dur(650) }
    Connections { target: look.hub; function onPlayTiles() { casAnim.restart(); } }

    function greeting() {
        let h = new Date().getHours();
        return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
    }

    Rectangle {
        id: panel
        width: look.panelW
        height: parent.height - 24
        x: 12 - (look.panelW + 24) * (1 - look.open)
        y: 12
        radius: 28
        color: Qt.rgba(look.theme.bg.r, look.theme.bg.g, look.theme.bg.b, 0.95)
        border.width: 1
        border.color: Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.3)
        MouseArea { anchors.fill: parent }
        HubSheen { on: look.hub.finish; radius: 28; wash: 0.02 }

        // a soft glow of the accent in the top corner
        Rectangle {
            width: parent.width; height: 260; radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.14) }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        SerpLogo {
            width: 46; height: 46
            x: parent.width - width - 28; y: 38
            tint: look.theme.accent
            opacity: 0.85
            RotationAnimation on rotation { from: -25; to: 0; duration: look.hub.dur(700); easing.type: Easing.OutBack; running: look.hub.active }
        }
        Column {
            id: head
            x: 30; y: 34
            spacing: 2
            Text {
                text: look.hub.mode === "power" ? "Power" : look.greeting()
                font.family: look.theme.fontFamily; font.pixelSize: 15
                color: look.theme.accent
            }
            Text {
                id: clock
                text: Qt.formatDateTime(new Date(), "hh:mm")
                font.family: look.theme.fontFamily; font.pixelSize: 64; font.weight: Font.Bold
                color: look.theme.text
            }
            Text {
                text: Qt.formatDateTime(new Date(), "dddd, d MMMM")
                font.family: look.theme.fontFamily; font.pixelSize: 14
                color: look.theme.subtext
            }
            Timer { interval: 1000; running: look.hub.active; repeat: true; triggeredOnStart: true; onTriggered: clock.text = Qt.formatDateTime(new Date(), "hh:mm") }
        }

        Item {
            id: list
            x: 16; y: head.y + head.height + 32
            width: parent.width - 32
            height: look.hub.tileList.length * look.rowH

            // the highlight that glides to the chosen row
            Rectangle {
                id: hi
                width: list.width; height: look.rowH - 6
                y: look.hub.sel * look.rowH + 3
                radius: 16
                readonly property bool conf: look.hub.confirmIdx === look.hub.sel
                color: conf ? Qt.rgba(look.theme.danger.r, look.theme.danger.g, look.theme.danger.b, 0.22) : Qt.rgba(look.theme.accent.r, look.theme.accent.g, look.theme.accent.b, 0.16)
                Behavior on y { NumberAnimation { duration: look.hub.dur(240); easing.type: Easing.OutCubic } }
                Rectangle {
                    width: 4; height: parent.height * 0.56; radius: 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: 6
                    color: hi.conf ? look.theme.danger : look.theme.accent
                }
            }

            Repeater {
                model: look.hub.tileList
                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool selected: look.hub.sel === index
                    readonly property bool confirming: look.hub.confirmIdx === index
                    readonly property real k: Math.max(0, Math.min(1, look.cascade * 1.7 - index * 0.06))
                    width: list.width; height: look.rowH
                    y: index * look.rowH
                    x: -40 * (1 - row.k)
                    opacity: row.k

                    Rectangle {
                        id: chip
                        x: 22; anchors.verticalCenter: parent.verticalCenter
                        width: 36; height: 36; radius: 11
                        color: row.confirming ? look.theme.danger : row.selected ? look.theme.accent : look.theme.surface
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Text {
                            anchors.centerIn: parent
                            text: row.modelData.icon || "\uf128"
                            font.family: look.theme.fontFamily; font.pixelSize: 17
                            color: row.selected || row.confirming ? look.theme.accentText : look.theme.text
                        }
                    }
                    Text {
                        anchors.left: chip.right; anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.confirming ? "Click again to " + (row.modelData.label || "").toLowerCase() : (row.modelData.label || "")
                        font.family: look.theme.fontFamily; font.pixelSize: 16; font.weight: row.selected ? Font.Bold : Font.Normal
                        color: row.confirming ? look.theme.danger : row.selected ? look.theme.text : look.theme.subtext
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.selected
                        text: "›"
                        font.family: look.theme.fontFamily; font.pixelSize: 22
                        color: look.theme.accent
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: look.hub.hover(row.index)
                        onPositionChanged: look.hub.hover(row.index)
                        onClicked: look.hub.activate(row.index)
                    }
                }
            }
        }

        // refined finish: the empty lower half carries a faint, slowly turning Serpantinum mark (hidden when music shows)
        SerpLogo {
            visible: look.hub.finish && !nowPlaying.has
            width: parent.width * 0.62; height: width
            anchors.horizontalCenter: parent.horizontalCenter
            y: list.y + list.height + Math.max(30, (parent.height - list.y - list.height - height) / 2 - 20)
            tint: look.theme.accent
            opacity: 0.07 * look.cascade
            RotationAnimation on rotation { from: 0; to: 360; duration: 90000; loops: Animation.Infinite; running: look.hub.active && look.hub.anim !== "off" }
        }
        NowPlaying {
            id: nowPlaying
            theme: look.theme
            live: look.hub.active
            x: 16; width: parent.width - 32; height: implicitHeight
            y: list.y + list.height + 26
            opacity: look.cascade
            transform: Translate { y: 20 * (1 - look.cascade) }
        }
        Text {
            id: hintText
            anchors.bottom: parent.bottom; anchors.bottomMargin: 22
            x: 30; width: parent.width - 60
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: look.hub.mode === "power" ? look.hub.powerHint : look.hub.hintShort
            font.family: look.theme.fontFamily; font.pixelSize: 11
            color: look.theme.subtext
        }
    }
}
