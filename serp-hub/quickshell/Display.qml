import QtQuick
import Quickshell
import Quickshell.Io

// Resolution / refresh-rate / rotation switcher, styled after the
// Monitors popup in ilyamiro's old dotfiles, but for Hyprland's Lua config.
// Changes are written to a managed block in your monitors.lua, then you get
// 15 seconds to keep them; otherwise they are undone automatically.
Item {
    id: disp

    property var theme
    property bool active: false
    property bool wasd: true      // W A S D work like the arrow keys (look.nav_wasd, via the Super menu)

    signal requestClose
    signal back

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/serp-hub"

    property var monitors: []
    property int monIdx: 0
    property var resList: []
    property int resIdx: 0
    property int rateIdx: 0
    property int transformIdx: 0
    property bool busy: false
    property int countdown: 0
    property string status: ""

    readonly property var mon: monitors.length > monIdx ? monitors[monIdx] : null
    readonly property var res: resList.length > resIdx ? resList[resIdx] : null
    readonly property var rates: res ? res.rates : []
    readonly property var rate: rates.length > rateIdx ? rates[rateIdx] : null
    readonly property bool changed: !!(mon && res && rate)
        && (res.w !== mon.width || res.h !== mon.height
            || Math.abs(rate.v - mon.refreshRate) > 0.5
            || transformIdx !== ((mon.transform || 0) % 4))

    function resLabel(w, h) {
        const k = w + "x" + h;
        const names = {
            "7680x4320": "8K", "5120x2880": "5K", "3840x2160": "4K", "3440x1440": "UWQHD",
            "2560x1600": "WQXGA", "2560x1440": "QHD", "2560x1080": "UWFHD", "1920x1200": "WUXGA",
            "1920x1080": "FHD", "1680x1050": "WSXGA+", "1600x900": "HD+", "1440x900": "WXGA+",
            "1366x768": "WXGA", "1280x1024": "SXGA", "1280x800": "WXGA", "1280x720": "HD",
            "1024x768": "XGA", "800x600": "SVGA", "720x480": "SD", "640x480": "VGA"
        };
        return names[k] || (h + "p");
    }

    function refresh() {
        status = "";
        if (!reader.running)
            reader.running = true;
    }

    function parseMonitors(text) {
        let arr;
        try {
            arr = JSON.parse(text);
        } catch (e) {
            status = "Couldn't read monitors from hyprctl";
            return;
        }
        if (!Array.isArray(arr))
            return;
        arr = arr.filter(m => !m.disabled);
        const keepName = mon ? mon.name : "";
        monitors = arr;
        let idx = arr.findIndex(m => m.name === keepName);
        if (idx < 0)
            idx = arr.findIndex(m => m.focused);
        monIdx = Math.max(0, idx);
        buildModes();
    }

    function buildModes() {
        const m = mon;
        if (!m) {
            resList = [];
            return;
        }
        const map = {};
        (m.availableModes || []).forEach(s => {
            const mm = /^(\d+)x(\d+)@([\d.]+)Hz$/.exec(String(s).trim());
            if (!mm)
                return;
            const key = mm[1] + "x" + mm[2];
            if (!map[key])
                map[key] = { w: +mm[1], h: +mm[2], key: key, byRound: {} };
            const v = parseFloat(mm[3]);
            const rk = Math.round(v);
            const prev = map[key].byRound[rk];
            if (!prev || v > prev.v)
                map[key].byRound[rk] = { v: v, s: mm[3] };
        });
        let list = Object.keys(map).map(k => {
            const o = map[k];
            const rs = Object.keys(o.byRound).map(x => o.byRound[x]).sort((a, b) => a.v - b.v);
            return { w: o.w, h: o.h, key: o.key, label: resLabel(o.w, o.h), rates: rs };
        });
        list.sort((a, b) => (b.w * b.h) - (a.w * a.h) || (b.w - a.w));

        // Keep the grid tidy: at most 10 entries, always including the current one.
        const MAX = 10;
        if (list.length > MAX) {
            const cur = list.find(o => o.w === m.width && o.h === m.height);
            list = list.slice(0, MAX);
            if (cur && !list.some(o => o.key === cur.key))
                list[MAX - 1] = cur;
        }
        resList = list;

        let ci = list.findIndex(o => o.w === m.width && o.h === m.height);
        resIdx = Math.max(0, ci);
        selectClosestRate(m.refreshRate);
        transformIdx = (m.transform || 0) % 4;
    }

    function selectClosestRate(target) {
        const rs = rates;
        if (!rs.length) {
            rateIdx = 0;
            return;
        }
        let best = 0;
        for (let i = 1; i < rs.length; i++) {
            if (Math.abs(rs[i].v - target) < Math.abs(rs[best].v - target))
                best = i;
        }
        rateIdx = best;
    }

    function chooseRes(i) {
        if (i < 0 || i >= resList.length || countdown > 0)
            return;
        const keepRate = rate ? rate.v : (mon ? mon.refreshRate : 60);
        resIdx = i;
        selectClosestRate(keepRate);
    }

    function apply() {
        if (!changed || busy || countdown > 0)
            return;
        const pos = mon.x + "x" + mon.y;
        const scale = String(Number(mon.scale || 1));
        setter.command = [bin, "monitor-set", mon.name, res.key + "@" + rate.s, pos, scale, String(transformIdx)];
        busy = true;
        status = "";
        setter.running = true;
    }

    function keep() {
        if (countdown <= 0)
            return;
        countdown = 0;
        cdTimer.stop();
        Quickshell.execDetached([bin, "monitor-keep"]);
        status = "Saved. It will stay like this after a restart.";
        refreshLater.restart();
    }

    function revert() {
        countdown = 0;
        cdTimer.stop();
        Quickshell.execDetached([bin, "monitor-revert"]);
        status = "Changed back.";
        refreshLater.restart();
    }

    function handleKey(event) {
        if (countdown > 0) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                keep();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backspace) {
                revert();
                event.accepted = true;
            }
            return;
        }
        let k = event.key;
        if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && wasd) {
            if (k === Qt.Key_W) k = Qt.Key_Up;
            else if (k === Qt.Key_A) k = Qt.Key_Left;
            else if (k === Qt.Key_S) k = Qt.Key_Down;
            else if (k === Qt.Key_D) k = Qt.Key_Right;
        }
        const real = event;
        event = { key: k, get accepted() { return real.accepted; }, set accepted(v) { real.accepted = v; } };
        if (event.key === Qt.Key_Left) {
            rateIdx = Math.max(0, rateIdx - 1);
        } else if (event.key === Qt.Key_Right) {
            rateIdx = Math.min(rates.length - 1, rateIdx + 1);
        } else if (event.key === Qt.Key_Up) {
            chooseRes(Math.max(0, resIdx - 2));
        } else if (event.key === Qt.Key_Down) {
            chooseRes(Math.min(resList.length - 1, resIdx + 2));
        } else if (event.key === Qt.Key_R) {
            transformIdx = (transformIdx + 1) % 4;
        } else if (event.key === Qt.Key_Tab && monitors.length > 1) {
            monIdx = (monIdx + 1) % monitors.length;
            buildModes();
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            apply();
        } else if (event.key === Qt.Key_Backspace) {
            back();
        } else {
            return;
        }
        event.accepted = true;
    }

    Process {
        id: reader
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            id: readerOut
            onStreamFinished: disp.parseMonitors(readerOut.text)
        }
    }

    Process {
        id: setter
        onExited: (exitCode, exitStatus) => {
            disp.busy = false;
            if (exitCode === 0) {
                disp.countdown = 15;
                cdTimer.restart();
            } else {
                disp.status = "That didn't work. Nothing was changed.";
            }
            refreshLater.restart();
        }
        // If the helper can't be started at all, onExited never fires;
        // don't leave the button stuck on "Applying…".
        onRunningChanged: {
            if (!running)
                startCheck.restart();
        }
    }

    Timer {
        id: startCheck
        interval: 500
        onTriggered: {
            if (disp.busy && !setter.running) {
                disp.busy = false;
                disp.status = "Couldn't run the display helper. Nothing was changed.";
            }
        }
    }

    Timer {
        id: cdTimer
        interval: 1000
        repeat: true
        onTriggered: {
            disp.countdown -= 1;
            if (disp.countdown <= 0)
                disp.revert();
        }
    }

    Timer {
        id: refreshLater
        interval: 900
        onTriggered: disp.refresh()
    }

    // ---- look ----
    width: card.width
    height: card.height
    visible: opacity > 0.01
    enabled: active
    opacity: active ? 1 : 0
    scale: active ? 1 : 0.93
    Behavior on opacity {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }
    Behavior on scale {
        NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
    }

    Rectangle {
        id: card
        width: 820
        height: 540
        radius: 30
        color: Qt.rgba(disp.theme.bg.r, disp.theme.bg.g, disp.theme.bg.b, 0.94)
        border.color: disp.theme.border
        border.width: 1
        Behavior on color { ColorAnimation { duration: 450 } }
        Behavior on border.color { ColorAnimation { duration: 450 } }

        MouseArea { anchors.fill: parent }

        // ---- top row: back button + monitor tabs ----
        Row {
            id: topRow
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 22
            spacing: 10

            Rectangle {
                width: 38
                height: 38
                radius: 19
                color: backMouse.containsMouse ? disp.theme.surfaceHi : disp.theme.surface
                Behavior on color { ColorAnimation { duration: 160 } }
                Text {
                    anchors.centerIn: parent
                    text: ""
                    font.family: disp.theme.fontFamily
                    font.pixelSize: 15
                    color: disp.theme.text
                }
                MouseArea {
                    id: backMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: disp.back()
                }
            }

            Repeater {
                model: disp.monitors
                delegate: Rectangle {
                    id: monTab
                    required property var modelData
                    required property int index
                    readonly property bool isOn: disp.monIdx === index
                    height: 38
                    width: tabText.implicitWidth + 30
                    radius: 19
                    color: isOn ? disp.theme.accent : disp.theme.surface
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Text {
                        id: tabText
                        anchors.centerIn: parent
                        text: monTab.modelData.name
                        font.family: disp.theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: monTab.isOn ? disp.theme.accentText : disp.theme.text
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (disp.countdown > 0)
                                return;
                            disp.monIdx = monTab.index;
                            disp.buildModes();
                        }
                    }
                }
            }
        }

        Text {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 30
            text: "Display"
            font.family: disp.theme.fontFamily
            font.pixelSize: 15
            font.weight: Font.Bold
            color: disp.theme.subtext
        }

        // ---- left: monitor preview ----
        Item {
            id: preview
            anchors.left: parent.left
            anchors.leftMargin: 30
            anchors.top: topRow.bottom
            anchors.topMargin: 30
            width: 280
            height: 300

            Rectangle {
                id: screenRect
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -24
                width: 260
                height: 150
                radius: 14
                color: disp.theme.surface
                border.color: disp.changed ? disp.theme.accent : disp.theme.border
                border.width: 3
                rotation: disp.transformIdx * 90
                Behavior on rotation {
                    NumberAnimation { duration: 520; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                }
                Behavior on border.color { ColorAnimation { duration: 250 } }
                Behavior on color { ColorAnimation { duration: 450 } }

                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ""
                        font.family: disp.theme.fontFamily
                        font.pixelSize: 26
                        color: disp.theme.accent
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: disp.mon ? disp.mon.name : "No monitor"
                        font.family: disp.theme.fontFamily
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: disp.theme.text
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: (disp.res && disp.rate) ? (disp.res.key + " @ " + Math.round(disp.rate.v) + "Hz") : ""
                        font.family: disp.theme.fontFamily
                        font.pixelSize: 12
                        color: disp.theme.subtext
                    }
                }
            }
            // stand
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.verticalCenter
                anchors.topMargin: 64
                width: 14
                height: 36
                radius: 4
                color: disp.theme.surfaceHi
                opacity: disp.transformIdx % 2 === 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.verticalCenter
                anchors.topMargin: 98
                width: 110
                height: 8
                radius: 4
                color: disp.theme.surfaceHi
            }

            Text {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: disp.status !== "" ? disp.status
                    : (disp.mon ? ((disp.mon.make || "") + " " + (disp.mon.model || "")).trim() : "")
                font.family: disp.theme.fontFamily
                font.pixelSize: 11
                color: disp.theme.subtext
            }
        }

        // ---- right: resolution grid ----
        Grid {
            id: resGrid
            anchors.top: topRow.bottom
            anchors.topMargin: 26
            anchors.right: parent.right
            anchors.rightMargin: 30
            columns: 2
            columnSpacing: 10
            rowSpacing: 8

            Repeater {
                model: disp.resList
                delegate: Rectangle {
                    id: resTile
                    required property var modelData
                    required property int index
                    readonly property bool isOn: disp.resIdx === index
                    width: 222
                    height: 34
                    radius: 12
                    color: isOn ? Qt.rgba(disp.theme.accent.r, disp.theme.accent.g, disp.theme.accent.b, 0.22)
                              : (resMouse.containsMouse ? disp.theme.surface : "transparent")
                    border.width: isOn ? 2 : 0
                    border.color: disp.theme.accent
                    Behavior on color { ColorAnimation { duration: 180 } }
                    scale: resMouse.pressed ? 0.96 : 1
                    Behavior on scale { NumberAnimation { duration: 140 } }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: resTile.modelData.label
                        font.family: disp.theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: resTile.isOn ? disp.theme.accent : disp.theme.text
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: resTile.modelData.key
                        font.family: disp.theme.fontFamily
                        font.pixelSize: 11
                        color: disp.theme.subtext
                    }
                    MouseArea {
                        id: resMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: disp.chooseRes(resTile.index)
                    }
                }
            }
        }

        // ---- rotation dial ----
        Item {
            id: dial
            anchors.left: resGrid.left
            anchors.leftMargin: 4
            anchors.top: resGrid.bottom
            anchors.topMargin: 16
            width: 60
            height: 60

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: dialMouse.containsMouse ? disp.theme.surfaceHi : disp.theme.surface
                Behavior on color { ColorAnimation { duration: 160 } }
            }
            Repeater {
                model: 4
                delegate: Rectangle {
                    required property int index
                    width: 2
                    height: 6
                    radius: 1
                    color: disp.theme.subtext
                    x: dial.width / 2 - 1 + Math.sin(index * Math.PI / 2) * 24
                    y: dial.height / 2 - 3 - Math.cos(index * Math.PI / 2) * 24
                    rotation: index * 90
                }
            }
            Rectangle {
                id: needle
                width: 4
                height: 22
                radius: 2
                color: disp.theme.accent
                x: dial.width / 2 - 2
                y: dial.height / 2 - 22
                transformOrigin: Item.Bottom
                rotation: disp.transformIdx * 90
                Behavior on rotation {
                    NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: 5
                color: disp.theme.accent
            }
            MouseArea {
                id: dialMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (disp.countdown === 0)
                        disp.transformIdx = (disp.transformIdx + 1) % 4;
                }
            }
        }
        Text {
            anchors.verticalCenter: dial.verticalCenter
            anchors.left: dial.right
            anchors.leftMargin: 12
            text: "Rotation  " + (disp.transformIdx * 90) + "°"
            font.family: disp.theme.fontFamily
            font.pixelSize: 12
            color: disp.theme.subtext
        }

        // ---- refresh-rate slider ----
        Item {
            id: slider
            anchors.left: resGrid.left
            anchors.right: resGrid.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 90
            height: 44
            readonly property int n: disp.rates.length
            readonly property real frac: n > 1 ? disp.rateIdx / (n - 1) : 0.5

            Rectangle {
                id: track
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: 8
                height: 8
                radius: 4
                color: disp.theme.surface
            }
            Rectangle {
                anchors.left: track.left
                anchors.verticalCenter: track.verticalCenter
                height: track.height
                radius: 4
                width: knob.x + knob.width / 2
                color: disp.theme.accent
            }
            Rectangle {
                id: knob
                width: 22
                height: 22
                radius: 11
                y: track.y + track.height / 2 - height / 2
                x: slider.frac * (slider.width - width)
                color: disp.theme.text
                border.color: disp.theme.accent
                border.width: 3
                scale: sliderMouse.pressed ? 1.2 : 1
                Behavior on x {
                    enabled: !sliderMouse.pressed
                    SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.25 }
                }
                Behavior on scale { NumberAnimation { duration: 140 } }
            }
            Repeater {
                model: disp.rates
                delegate: Text {
                    required property var modelData
                    required property int index
                    readonly property real fx: slider.n > 1 ? index / (slider.n - 1) : 0.5
                    x: 11 + fx * (slider.width - 22) - width / 2
                    y: track.y + 18
                    text: Math.round(modelData.v)
                    font.family: disp.theme.fontFamily
                    font.pixelSize: 11
                    font.weight: index === disp.rateIdx ? Font.Bold : Font.Normal
                    color: index === disp.rateIdx ? disp.theme.accent : disp.theme.subtext
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
            }
            MouseArea {
                id: sliderMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                enabled: slider.n > 1 && disp.countdown === 0
                function setFrom(mx) {
                    const f = Math.max(0, Math.min(1, (mx - 11) / (slider.width - 22)));
                    disp.rateIdx = Math.round(f * (slider.n - 1));
                }
                onPressed: (m) => sliderMouse.setFrom(m.x)
                onPositionChanged: (m) => { if (sliderMouse.pressed) sliderMouse.setFrom(m.x); }
            }
        }
        Text {
            anchors.left: slider.left
            anchors.bottom: slider.top
            anchors.bottomMargin: 6
            text: "Refresh rate  " + (disp.rate ? disp.rate.s + " Hz" : "")
            font.family: disp.theme.fontFamily
            font.pixelSize: 12
            color: disp.theme.subtext
        }

        // ---- bottom bar: apply / keep / revert ----
        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 22
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: disp.countdown > 0
                text: "Keep these settings?  Changing back in " + disp.countdown + "s"
                font.family: disp.theme.fontFamily
                font.pixelSize: 12
                color: disp.theme.text
            }

            Rectangle {
                visible: disp.countdown > 0
                width: 96
                height: 40
                radius: 20
                color: revertMouse.containsMouse ? disp.theme.surfaceHi : disp.theme.surface
                Behavior on color { ColorAnimation { duration: 160 } }
                Text {
                    anchors.centerIn: parent
                    text: "Revert"
                    font.family: disp.theme.fontFamily
                    font.pixelSize: 13
                    color: disp.theme.text
                }
                MouseArea {
                    id: revertMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: disp.revert()
                }
            }

            Rectangle {
                id: mainBtn
                readonly property bool confirming: disp.countdown > 0
                readonly property bool usable: confirming || (disp.changed && !disp.busy)
                width: 120
                height: 40
                radius: 20
                color: usable ? disp.theme.accent : disp.theme.surface
                opacity: usable ? 1 : 0.6
                scale: mainMouse.pressed ? 0.95 : (mainMouse.containsMouse && usable ? 1.05 : 1)
                Behavior on color { ColorAnimation { duration: 220 } }
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Text {
                    anchors.centerIn: parent
                    text: mainBtn.confirming ? "  Keep" : disp.busy ? "Applying…" : "  Apply"
                    font.family: disp.theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: mainBtn.usable ? disp.theme.accentText : disp.theme.subtext
                }
                MouseArea {
                    id: mainMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mainBtn.confirming ? disp.keep() : disp.apply()
                }
            }
        }
    }
}
