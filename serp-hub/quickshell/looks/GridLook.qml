import QtQuick

// Grid: the original Super menu. A card with the clock on top and big tiles that pop in one after another.
Item {
    id: look
    property var hub
    property var theme
    readonly property int keyCols: 4

    readonly property int tileW: 136
    readonly property int tileH: 116
    readonly property int gap: 12

    enabled: hub.active
    visible: card.opacity > 0.01

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: grid.width + 56
        height: header.height + grid.height + footer.height + 92
        radius: 30
        color: Qt.rgba(look.theme.bg.r, look.theme.bg.g, look.theme.bg.b, 0.94)
        border.color: look.theme.border
        border.width: 1
        HubSheen { on: look.hub.finish; radius: card.radius; wash: 0.025 }
        opacity: look.hub.active ? 1 : 0
        scale: look.hub.active ? 1 : 0.93
        Behavior on opacity { NumberAnimation { duration: look.hub.dur(220); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: look.hub.dur(340); easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
        Behavior on color { ColorAnimation { duration: 450 } }
        Behavior on border.color { ColorAnimation { duration: 450 } }
        Behavior on height { NumberAnimation { duration: look.hub.dur(260); easing.type: Easing.OutCubic } }

        // Swallow clicks so they don't fall through to the backdrop.
        MouseArea { anchors.fill: parent }

        SerpLogo {
            width: 30; height: 30
            x: 22; y: 24
            tint: look.theme.accent
            opacity: 0.8
        }
        Column {
            id: header
            anchors.top: parent.top
            anchors.topMargin: 28
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            Text {
                id: clock
                anchors.horizontalCenter: parent.horizontalCenter
                color: look.theme.text
                font.family: look.theme.fontFamily
                font.pixelSize: 40
                font.weight: Font.Bold
                text: Qt.formatDateTime(new Date(), "hh:mm")
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: look.theme.subtext
                font.family: look.theme.fontFamily
                font.pixelSize: 13
                text: look.hub.mode === "power" ? "Power" : Qt.formatDateTime(new Date(), "dddd, d MMMM")
            }
            Timer {
                interval: 1000; running: look.hub.active; repeat: true; triggeredOnStart: true
                onTriggered: clock.text = Qt.formatDateTime(new Date(), "hh:mm")
            }
        }

        Grid {
            id: grid
            anchors.top: header.bottom
            anchors.topMargin: 22
            anchors.horizontalCenter: parent.horizontalCenter
            columns: look.keyCols
            spacing: look.gap

            Repeater {
                model: look.hub.tileList
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool selected: look.hub.sel === index
                    readonly property bool confirming: look.hub.confirmIdx === index

                    width: look.tileW
                    height: look.tileH
                    radius: 22
                    color: confirming ? Qt.rgba(look.theme.danger.r, look.theme.danger.g, look.theme.danger.b, 0.25)
                         : selected ? look.theme.surfaceHi : look.theme.surface
                    border.width: 2
                    border.color: confirming ? look.theme.danger : selected ? look.theme.accent
                                 : (look.hub.finish ? Qt.rgba(look.theme.border.r, look.theme.border.g, look.theme.border.b, 0.7) : "transparent")
                    Behavior on color { ColorAnimation { duration: 180 } }
                    HubSheen { on: look.hub.finish; radius: 22; wash: parent.selected ? 0.06 : 0.035; strength: 0.8 }
                    Behavior on border.color { ColorAnimation { duration: 180 } }

                    scale: mouse.pressed ? 0.94 : (selected ? 1.04 : 1)
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2 } }

                    // Entrance animation: tiles pop in one after another.
                    opacity: 0
                    transform: Translate { id: shift; y: 16 }
                    SequentialAnimation {
                        id: enter
                        PauseAnimation { duration: look.hub.dur(tile.index * 26) }
                        ParallelAnimation {
                            NumberAnimation { target: tile; property: "opacity"; to: 1; duration: look.hub.dur(240); easing.type: Easing.OutCubic }
                            NumberAnimation { target: shift; property: "y"; to: 0; duration: look.hub.dur(380); easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                        }
                    }
                    function play() { enter.stop(); tile.opacity = 0; shift.y = 16; enter.start(); }
                    Connections { target: look.hub; function onPlayTiles() { tile.play(); } }
                    Component.onCompleted: play()

                    Column {
                        anchors.centerIn: parent
                        spacing: 10
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.icon || "\uf128"
                            font.family: look.theme.fontFamily
                            font.pixelSize: 30
                            color: tile.confirming ? look.theme.danger : tile.selected ? look.theme.accent : look.theme.text
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.confirming ? "Click again" : (tile.modelData.label || "")
                            width: Math.min(implicitWidth, tile.width - 12)
                            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
                            font.family: look.theme.fontFamily
                            font.pixelSize: 13
                            color: tile.selected ? look.theme.text : look.theme.subtext
                        }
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

        Text {
            id: footer
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
            anchors.horizontalCenter: parent.horizontalCenter
            text: look.hub.mode === "power" ? look.hub.powerHint : look.hub.hint
            color: look.theme.subtext
            opacity: 0.7
            font.family: look.theme.fontFamily
            font.pixelSize: 11
        }
    }
}
