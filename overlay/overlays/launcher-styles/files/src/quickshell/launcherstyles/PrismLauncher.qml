import QtQuick
import QtQuick.Effects
import Quickshell
import "../"

// launcher-styles: Prism. A glass bar near the top of the screen with a band of split light running through it
// on every key. With an empty box, your most used apps flip up as tiles; while typing, results cascade in as
// cards grouped by kind, and the chosen card leans towards you. Tab shows the chosen app's own quick actions.
Item {
    id: pr
    property var host: null
    property var eng: null
    readonly property int introMs: 520
    readonly property int outroMs: 240
    readonly property bool horizontal: pr.eng && pr.eng.query.trim() === ""

    readonly property color acc: ThemeBackend.mauve
    readonly property color accA: pr.host ? pr.host.hue(pr.acc, 0.09) : pr.acc
    readonly property color accB: pr.host ? pr.host.hue(pr.acc, -0.09) : pr.acc
    readonly property real t: pr.host ? pr.host.shown : 0
    readonly property real lt: pr.host ? pr.host.launchT : 0
    readonly property bool typing: pr.eng && pr.eng.query.trim() !== ""
    function s(v) { return Scaler.s(v); }
    function dur(ms) { return pr.host ? pr.host.dur(ms) : ms; }

    readonly property real panelW: Math.min(pr.s(760), pr.width * 0.56)

    // which results have already cascaded in, so late file hits don't replay it for the rest
    property int settledVersion: -1
    property int settledCount: 0
    Connections {
        target: pr.eng
        function onResultsChanged() { Qt.callLater(() => { pr.settledVersion = pr.eng.version; pr.settledCount = pr.eng.results.length; }); }
    }

    Item {
        id: panel
        width: pr.panelW
        height: pr.height
        x: (pr.width - width) / 2
        y: pr.height * 0.2 - pr.s(26) * (1 - pr.host.outC(pr.t))
        opacity: Math.min(1, pr.t * 1.6) * (1 - 0.15 * pr.lt)

        // ---- the bar -------------------------------------------------------------------------------------------
        Item {
            id: bar
            width: parent.width * (0.72 + 0.28 * pr.host.outBack(pr.host.seg(pr.t, 0, 0.75)))
            height: pr.s(68)
            x: (parent.width - width) / 2

            RectangularShadow {
                anchors.fill: barBody
                radius: barBody.radius
                blur: pr.s(42)
                spread: pr.s(2)
                color: Qt.alpha(pr.acc, 0.35 + 0.25 * pulse.v)
            }
            // gradient rim: the bar sits inside a slightly larger accent-to-hue gradient
            Rectangle {
                id: rim
                anchors.fill: parent
                radius: height / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: pr.accA }
                    GradientStop { position: 0.5; color: pr.acc }
                    GradientStop { position: 1; color: pr.accB }
                }
            }
            Rectangle {
                id: barBody
                anchors.fill: parent
                anchors.margins: Math.max(1.5, pr.s(1.6))
                radius: height / 2
                color: Qt.alpha(ThemeBackend.base, 0.94)
                SerpSheen { radius: barBody.radius; wash: 0.035 }
            }
            // the light band, kept inside the bar's rounded shape
            Item {
                id: sweepWrap
                anchors.fill: barBody
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: barMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                Rectangle {
                    id: sweep
                    width: pr.s(220); height: parent.height * 2.2
                    y: -parent.height * 0.6
                    rotation: 18
                    x: -width + (parent.width + width * 2) * sweepT.v
                    opacity: 0.55 * (1 - sweepT.v * 0.4)
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.3; color: Qt.alpha(pr.accA, 0.25) }
                        GradientStop { position: 0.5; color: Qt.alpha(Qt.lighter(pr.acc, 1.5), 0.45) }
                        GradientStop { position: 0.7; color: Qt.alpha(pr.accB, 0.25) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }
            }
            Rectangle { id: barMask; anchors.fill: barBody; radius: barBody.radius; visible: false; layer.enabled: true }

            Text {
                id: glass
                anchors.left: barBody.left; anchors.leftMargin: pr.s(24)
                anchors.verticalCenter: barBody.verticalCenter
                text: pr.eng && pr.eng.query.startsWith(">") ? "󰆍" : (pr.eng && pr.eng.query.startsWith("?") ? "󰖟" : (pr.eng && pr.eng.query.startsWith(":") ? "󰞅" : "󰍉"))
                font.family: "Symbols Nerd Font"; font.pixelSize: pr.s(24)
                color: pr.acc
                scale: 1 + 0.18 * pulse.v
            }
            Text {
                id: queryText
                anchors.left: glass.right; anchors.leftMargin: pr.s(16)
                anchors.right: kindChip.left; anchors.rightMargin: pr.s(12)
                anchors.verticalCenter: barBody.verticalCenter
                text: pr.eng ? pr.eng.query : ""
                font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(23); font.weight: Font.Medium
                color: ThemeBackend.text
                elide: Text.ElideLeft
                Text {
                    visible: parent.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search apps, settings, windows, files…"
                    font: parent.font
                    color: Qt.alpha(ThemeBackend.subtext0, 0.7)
                }
                Rectangle {
                    id: caret
                    width: Math.max(2, pr.s(2.5)); height: parent.font.pixelSize * 1.15
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: parent.text === "" ? 0 : Math.min(parent.width, parent.contentWidth) + pr.s(3)
                    color: pr.acc
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite; running: pr.host && pr.host.overlayOpen
                        NumberAnimation { to: 1; duration: 0 }
                        PauseAnimation { duration: 520 }
                        NumberAnimation { to: 0.1; duration: 180 }
                        PauseAnimation { duration: 320 }
                        NumberAnimation { to: 1; duration: 180 }
                    }
                }
            }
            Rectangle {
                id: kindChip
                anchors.right: barBody.right; anchors.rightMargin: pr.s(14)
                anchors.verticalCenter: barBody.verticalCenter
                height: pr.s(30)
                width: chipText.implicitWidth + pr.s(22)
                radius: height / 2
                visible: chipText.text !== ""
                color: Qt.alpha(pr.acc, pr.eng && pr.eng.actionsOpen ? 0.9 : 0.16)
                Behavior on color { ColorAnimation { duration: 140 } }
                Text {
                    id: chipText
                    anchors.centerIn: parent
                    text: pr.eng && pr.eng.actions.length > 0 ? (pr.eng.actionsOpen ? "Esc  back" : "Tab  actions")
                        : (pr.eng && pr.eng.current && pr.typing ? pr.eng.current.section : "")
                    font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(12); font.weight: Font.Bold
                    color: pr.eng && pr.eng.actionsOpen ? ThemeBackend.crust : pr.acc
                }
            }
        }

        // ---- empty box: frequent apps flip up as tiles --------------------------------------------------------------
        Item {
            id: tiles
            visible: !pr.typing
            anchors.top: bar.bottom; anchors.topMargin: pr.s(26)
            width: parent.width
            height: grid.y + grid.height    // the grid sits below the "MOST USED" label
            Text {
                id: freqLabel
                text: "MOST USED"
                font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(11); font.weight: Font.Bold; font.letterSpacing: pr.s(2.5)
                color: Qt.alpha(pr.acc, 0.85)
                x: pr.s(8)
                opacity: pr.host.seg(pr.t, 0.3, 0.8)
            }
            Grid {
                id: grid
                y: pr.s(26)
                width: parent.width
                columns: 5
                spacing: pr.s(12)
                readonly property real cell: (width - spacing * (columns - 1)) / columns
                Repeater {
                    model: pr.typing || !pr.eng ? [] : pr.eng.results
                    delegate: Item {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool sel: pr.eng.selected === index
                        width: grid.cell; height: grid.cell * 0.92
                        property real enter: 1
                        Component.onCompleted: {
                            if (pr.settledVersion === pr.eng.version && tile.index < pr.settledCount) return;
                            tile.enter = 0;
                            tileIn.start();
                        }
                        SequentialAnimation {
                            id: tileIn
                            PauseAnimation { duration: pr.dur(80 + tile.index * 38) }
                            NumberAnimation { target: tile; property: "enter"; to: 1; duration: pr.dur(460); easing.type: Easing.OutBack; easing.overshoot: 1.4 }
                        }
                        readonly property real e: Math.min(tile.enter, pr.host.seg(pr.t, 0.15, 1) * 1.4)
                        opacity: Math.min(1, tile.e * 1.3)
                        transform: [
                            Rotation { origin.x: tile.width / 2; origin.y: tile.height; axis { x: 1; y: 0; z: 0 } angle: 70 * (1 - tile.e) },
                            Translate { y: (tile.sel ? -pr.s(6) : 0) + pr.s(20) * (1 - tile.e) }
                        ]
                        Rectangle {
                            id: tileBg
                            anchors.fill: parent
                            radius: pr.s(22)
                            color: tile.sel ? Qt.alpha(pr.acc, 0.22) : Qt.alpha(ThemeBackend.base, 0.86)
                            border.width: tile.sel ? Math.max(2, pr.s(2)) : 1
                            border.color: tile.sel ? pr.acc : Qt.alpha(pr.acc, SerpLook.finishRefined ? 0.26 : 0.18)
                            Behavior on color { ColorAnimation { duration: 160 } }
                            SerpSheen { radius: tileBg.radius; wash: tile.sel ? 0.07 : 0.04; tint: tile.sel ? Qt.lighter(pr.acc, 1.4) : "white" }
                            scale: tile.sel ? 1.04 : 1
                            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                        }
                        RectangularShadow {
                            anchors.fill: tileBg; z: -1
                            radius: tileBg.radius; blur: pr.s(30)
                            color: Qt.alpha(pr.acc, tile.sel ? 0.45 : 0)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                        LauncherIcon {
                            width: grid.cell * 0.42; height: width
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: grid.cell * 0.16
                            icon: tile.modelData.icon; glyph: tile.modelData.fontIcon; glyphColor: pr.acc
                            scale: tile.sel ? 1.1 : 1
                            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: grid.cell * 0.66
                            width: parent.width - pr.s(14)
                            horizontalAlignment: Text.AlignHCenter
                            text: tile.modelData.name
                            elide: Text.ElideRight
                            font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(13); font.weight: tile.sel ? Font.Bold : Font.Medium
                            color: tile.sel ? (SerpLook.finishRefined ? Qt.lighter(pr.acc, 1.35) : pr.acc) : ThemeBackend.text
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: if (pr.host.pointerLive && pr.eng.selected !== tile.index) pr.eng.selected = tile.index
                            onClicked: pr.eng.activate(tile.index)
                        }
                    }
                }
            }
        }

        // ---- typing: cards cascade in --------------------------------------------------------------------------------
        ListView {
            id: list
            visible: pr.typing
            anchors.top: bar.bottom; anchors.topMargin: pr.s(18)
            x: -pr.s(24)
            width: parent.width + pr.s(48)
            height: Math.min(contentHeight, pr.height * 0.6)
            clip: true
            interactive: contentHeight > height
            spacing: pr.s(6)
            model: pr.typing && pr.eng ? pr.eng.results : []
            currentIndex: pr.eng ? pr.eng.selected : -1
            highlightFollowsCurrentItem: false
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            boundsBehavior: Flickable.StopAtBounds
            delegate: Item {
                id: card
                required property var modelData
                required property int index
                readonly property bool sel: pr.eng.selected === index
                readonly property bool isTop: index === 0 && modelData.kind !== "hint"
                readonly property bool newSection: index === 0 || pr.eng.results[index - 1].section !== modelData.section
                readonly property real cardH: card.isTop ? pr.s(84) : pr.s(58)
                readonly property real headH: card.newSection && !card.isTop && modelData.section !== "" ? pr.s(30) : 0
                readonly property bool showActions: card.sel && pr.eng.actionsOpen
                width: list.width
                height: card.headH + card.cardH + (card.showActions ? pr.s(50) : 0)
                Behavior on height { NumberAnimation { duration: pr.dur(200); easing.type: Easing.OutCubic } }

                property real enter: 1
                Component.onCompleted: {
                    if (pr.settledVersion === pr.eng.version && card.index < pr.settledCount) return;
                    card.enter = 0;
                    cardIn.start();
                }
                SequentialAnimation {
                    id: cardIn
                    PauseAnimation { duration: pr.dur(Math.min(card.index, 10) * 30) }
                    NumberAnimation { target: card; property: "enter"; to: 1; duration: pr.dur(340); easing.type: Easing.OutCubic }
                }

                Text {
                    visible: card.headH > 0
                    x: pr.s(34); y: pr.s(10)
                    text: card.modelData.section.toUpperCase()
                    font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(11); font.weight: Font.Bold; font.letterSpacing: pr.s(2.5)
                    color: Qt.alpha(pr.acc, 0.85)
                    opacity: card.enter
                }

                Item {
                    id: face
                    y: card.headH
                    x: pr.s(24)
                    width: parent.width - pr.s(48)
                    height: card.cardH + (card.showActions ? pr.s(50) : 0)
                    opacity: card.enter * (pr.lt > 0 && !card.sel ? 1 - pr.lt : 1)
                    transform: [
                        Rotation {
                            origin.x: card.enter < 1 ? 0 : face.width / 2; origin.y: face.height / 2
                            axis { x: 0; y: 1; z: 0 }
                            angle: -28 * (1 - card.enter) + (card.sel ? 2.5 : 0)
                            Behavior on angle { enabled: card.enter >= 1; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        },
                        Translate { x: pr.s(30) * (1 - card.enter) + (card.sel ? pr.s(30) * pr.lt : 0) }
                    ]
                    Behavior on height { NumberAnimation { duration: pr.dur(200); easing.type: Easing.OutCubic } }

                    RectangularShadow {
                        anchors.fill: cardBg
                        radius: cardBg.radius; blur: pr.s(26)
                        color: Qt.alpha(pr.acc, card.sel ? 0.4 : 0)
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }
                    Rectangle {
                        id: cardRim
                        anchors.fill: parent
                        radius: pr.s(18)
                        visible: card.sel
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: pr.accA }
                            GradientStop { position: 1; color: pr.accB }
                        }
                    }
                    Rectangle {
                        id: cardBg
                        anchors.fill: parent
                        anchors.margins: card.sel ? Math.max(1.5, pr.s(1.6)) : 0
                        radius: pr.s(18) - anchors.margins
                        color: card.isTop ? Qt.alpha(Qt.tint(ThemeBackend.base, Qt.alpha(pr.acc, 0.16)), 0.95)
                                        : (card.sel ? Qt.alpha(Qt.tint(ThemeBackend.base, Qt.alpha(pr.acc, 0.1)), 0.96) : Qt.alpha(ThemeBackend.base, 0.86))
                        border.width: card.sel ? 0 : 1
                        border.color: Qt.alpha(pr.acc, SerpLook.finishRefined ? 0.2 : 0.12)
                        clip: true
                        SerpSheen { radius: cardBg.radius; wash: 0.03; strength: card.sel ? 1.2 : 0.8 }
                        // a glint runs across the chosen card
                        Rectangle {
                            visible: card.sel
                            width: pr.s(90); height: parent.height * 3
                            y: -parent.height; rotation: 20
                            x: -width + (parent.width + width * 2) * glint.v
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: "transparent" }
                                GradientStop { position: 0.5; color: Qt.alpha("#ffffff", 0.07) }
                                GradientStop { position: 1; color: "transparent" }
                            }
                            QtObject { id: glint; property real v: 1 }
                            NumberAnimation { id: glintAnim; target: glint; property: "v"; from: 0; to: 1; duration: pr.dur(700); easing.type: Easing.OutCubic }
                            Connections { target: card; function onSelChanged() { if (card.sel) glintAnim.restart(); } }
                        }
                    }

                    Rectangle {
                        id: iconPlate
                        x: pr.s(12)
                        y: (card.cardH - height) / 2
                        width: card.isTop ? pr.s(60) : pr.s(40); height: width
                        radius: width * 0.3
                        color: Qt.alpha(pr.acc, card.sel || card.isTop ? 0.18 : 0.08)
                        LauncherIcon {
                            anchors.centerIn: parent
                            width: parent.width * 0.78; height: width
                            icon: card.modelData.icon; glyph: card.modelData.fontIcon; glyphColor: pr.acc
                        }
                    }
                    Column {
                        anchors.left: iconPlate.right; anchors.leftMargin: pr.s(14)
                        anchors.right: parent.right; anchors.rightMargin: pr.s(16)
                        y: (card.cardH - height) / 2
                        spacing: pr.s(2)
                        Text {
                            width: parent.width
                            text: card.modelData.name
                            elide: Text.ElideRight
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: card.isTop ? pr.s(21) : pr.s(15)
                            font.weight: card.isTop || card.sel ? Font.Bold : Font.Medium
                            color: card.sel ? Qt.lighter(pr.acc, 1.25) : ThemeBackend.text
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: card.modelData.description
                            elide: Text.ElideRight
                            font.family: ThemeBackend.fontFamily; font.pixelSize: card.isTop ? pr.s(13) : pr.s(12)
                            color: ThemeBackend.subtext0
                        }
                    }
                    Text {
                        visible: card.isTop
                        anchors.right: parent.right; anchors.rightMargin: pr.s(18)
                        y: pr.s(10)
                        text: "TOP HIT"
                        font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(10); font.weight: Font.Bold; font.letterSpacing: pr.s(2)
                        color: pr.acc
                    }
                    // the app's own quick actions
                    Row {
                        visible: card.showActions
                        x: iconPlate.x + iconPlate.width + pr.s(14)
                        y: card.cardH - pr.s(4)
                        spacing: pr.s(8)
                        Repeater {
                            model: card.showActions ? pr.eng.actions : []
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool on: pr.eng.actionIndex === index
                                height: pr.s(34); width: actTxt.implicitWidth + pr.s(26)
                                radius: height / 2
                                color: on ? pr.acc : Qt.alpha(pr.acc, 0.14)
                                Text {
                                    id: actTxt
                                    anchors.centerIn: parent
                                    text: parent.modelData.name
                                    font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(13); font.weight: Font.Bold
                                    color: parent.on ? ThemeBackend.crust : ThemeBackend.text
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pr.eng.runAction(parent.modelData.index) }
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.bottomMargin: card.showActions ? pr.s(50) : 0
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: if (pr.host.pointerLive && pr.eng.selected !== card.index && !pr.eng.actionsOpen) pr.eng.selected = card.index
                        onClicked: pr.eng.activate(card.index)
                    }
                }
            }
        }

        // ---- hints --------------------------------------------------------------------------------------------------
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: (pr.typing ? list.y + list.height : tiles.y + tiles.height) + pr.s(18)
            spacing: pr.s(18)
            opacity: 0.8 * pr.host.seg(pr.t, 0.5, 1)
            Repeater {
                model: [["↵", "open"], ["Tab", "actions"], [">", "run"], ["?", "web"], [":", "emoji"], ["=", "maths"]]
                delegate: Row {
                    required property var modelData
                    spacing: pr.s(6)
                    Rectangle {
                        width: Math.max(height, k.implicitWidth + pr.s(12)); height: pr.s(22); radius: pr.s(7)
                        color: Qt.alpha(pr.acc, 0.14)
                        Text { id: k; anchors.centerIn: parent; text: parent.parent.modelData[0]; font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(11); font.weight: Font.Bold; color: pr.acc }
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; font.family: ThemeBackend.fontFamily; font.pixelSize: pr.s(12); color: ThemeBackend.subtext0 }
                }
            }
        }
    }

    // ---- motion sources ---------------------------------------------------------------------------------------------
    QtObject { id: sweepT; property real v: 1 }
    NumberAnimation { id: sweepAnim; target: sweepT; property: "v"; from: 0; to: 1; duration: pr.dur(720); easing.type: Easing.OutCubic }
    QtObject { id: pulse; property real v: 0 }
    SequentialAnimation {
        id: pulseAnim
        NumberAnimation { target: pulse; property: "v"; to: 1; duration: pr.dur(70) }
        NumberAnimation { target: pulse; property: "v"; to: 0; duration: pr.dur(380); easing.type: Easing.OutCubic }
    }
    Connections {
        target: pr.eng
        function onQueryChanged() { if (!pr.host.still) { sweepAnim.restart(); pulseAnim.restart(); } }
        function onOpenChanged() { if (pr.eng.open && !pr.host.still) sweepAnim.restart(); }
    }
}
