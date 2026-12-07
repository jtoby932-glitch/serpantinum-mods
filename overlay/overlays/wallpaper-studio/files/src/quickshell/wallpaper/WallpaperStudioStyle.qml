pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"
import "../reusables"

// wallpaper-studio: the panel picker layouts, chosen by the picker style (wallpaperPicker.style):
//   studio   - big preview + details on the left, thumbnail grid on the right
//   showcase - the selected wallpaper fills the panel, details over it, a filmstrip underneath
//   compact  - a low panel at the bottom: one row of thumbnails and a details bar
// Click selects, double-click or Enter applies (configurable). "Theme colours" shows the palette a wallpaper
// would give (from ~/.local/bin/serp-wallpaper-preview, a matugen dry run with the same rules as applying).
// Options are look.wp_* in ~/.config/serp-settings/hypr.ini, set from Settings > Theme > Wallpaper picker.
// The host (WallpaperPicker.qml) owns data, filters, search, favourites and applying; its toolbar is placed in
// this panel's header through host.contentTop.
Item {
    id: root
    required property var host

    function s(v) { return root.host.s(v); }

    readonly property string variant: ["studio", "showcase", "compact"].indexOf(root.host.pickerStyle) >= 0 ? root.host.pickerStyle : "studio"
    readonly property bool isStrip: root.variant !== "studio"

    // ---- options -------------------------------------------------------------------------------------
    property string thumbSize: "medium"     // small / medium / large
    property string clickMode: "select"     // select / apply
    property bool closeAfter: false
    property string names: "hover"          // hover / always / never
    property string startIn: "all"          // all / favorites / recent
    property bool showPreview: true
    property bool showPalette: true
    property string anim: "full"            // full / subtle / off
    property real scrollSpeed: 4            // read by SmoothWheel

    function dur(ms) { return root.anim === "off" ? 0 : root.anim === "subtle" ? Math.round(ms * 0.6) : ms; }

    function _opt(t, key, def) {
        let m = t.match(new RegExp("^look\\.wp_" + key + "=(.*)$", "m"));
        return m ? m[1].trim() : def;
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let t = text();
            root.thumbSize = root._opt(t, "thumb", "medium");
            root.clickMode = root._opt(t, "click", "select");
            root.closeAfter = root._opt(t, "close", "false") === "true";
            root.names = root._opt(t, "names", "hover");
            root.startIn = root._opt(t, "start", "all");
            root.showPreview = root._opt(t, "preview", "true") !== "false";
            root.showPalette = root._opt(t, "palette", "true") !== "false";
            root.anim = root._opt(t, "anim", "full");
            let sp = t.match(/^look\.settings_scroll=([0-9.]+)$/m);
            root.scrollSpeed = sp ? Number(sp[1]) : 4;
        }
    }

    // ---- selection / current -------------------------------------------------------------------------
    readonly property var model: root.host.wallpaperModel
    readonly property int curIdx: root.host.pickerView ? root.host.pickerView.currentIndex : -1
    readonly property var curItem: {
        let _c = root.model ? root.model.count : 0;
        return (root.curIdx >= 0 && root.curIdx < _c) ? root.model.get(root.curIdx) : null;
    }
    readonly property string curFile: root.curItem && root.curItem.fileName ? String(root.curItem.fileName) : ""
    readonly property bool curIsVideo: !!(root.curItem && root.curItem.isVideo)
    readonly property string inUseKey: root.host.targetWallName ? root.host.getCleanBaseName(String(root.host.targetWallName).split("/").pop()) : ""
    function isInUse(fn) { return fn !== "" && root.inUseKey !== "" && root.host.getCleanBaseName(fn) === root.inUseKey; }
    function isFav(fn) { let _v = root.host.favoriteKeys; return fn !== "" && root.host.favoriteKeys[root.host.getCleanBaseName(fn)] === true; }
    readonly property bool curInUse: root.isInUse(root.curFile)

    function localPath(item) {
        if (!item || !item.fileName) return "";
        let fn = String(item.fileName);
        let lookup = root.host.thumbLookup[fn] || root.host.thumbLookup[root.host.getCleanBaseName(fn)] || {};
        if (item.isVideo) return lookup.posterPath ? String(lookup.posterPath).replace(/^file:\/\//, "") : "";
        if (root.host.currentFilter === "Search" && !root.host.isDownloaded(fn)) return "";
        return String(lookup.filePath || (root.host.srcDir + "/" + root.host.getOriginalFileName(fn))).replace(/^file:\/\//, "");
    }
    function fullPath(item) {
        if (!item || !item.fileName) return "";
        let p = root.localPath(item);
        if (p) return "file://" + p;
        return String(item.isVideo ? (item.posterUrl || "") : (item.fileUrl || ""));
    }
    function niceName(fn) {
        let n = String(fn || "").replace(/\.[a-z0-9]+$/i, "").replace(/[_]+/g, " ").replace(/\s+/g, " ").trim();
        n = n.replace(/^\d+\.\s*/, "");
        return n.length ? n.charAt(0).toUpperCase() + n.slice(1) : "";
    }
    function chips() {
        let out = [];
        if (!root.curItem) return out;
        if (root.curIsVideo) out.push("󰕧  Video");
        if (root.isFav(root.curFile)) out.push("󰋑  Favourite");
        let b = String(root.curItem.bucket || "");
        if (b && ["All", "History", "Favorites"].indexOf(b) < 0) out.push("●  " + b);
        if (root.host.currentFilter === "Search") out.push("󰇚  Online");
        let ext = (root.curFile.match(/\.([a-z0-9]+)$/i) || ["", ""])[1].toUpperCase();
        if (ext) out.push(ext);
        return out;
    }

    function applyCurrent() {
        if (root.curItem && !root.host.isApplying) root.host.applyWallpaper(root.curFile, root.curIsVideo);
    }
    function select(idx) {
        root.host.initialFocusSet = true;
        root.host.pickerView.currentIndex = idx;
    }
    function shuffle() {
        let n = root.model ? root.model.count : 0;
        if (n < 2 || root.host.isApplying) return;
        let idx = root.curIdx;
        for (let tries = 0; tries < 12 && (idx === root.curIdx || root.isInUse(String(root.model.get(idx).fileName))); tries++)
            idx = Math.floor(Math.random() * n);
        root.select(idx);
        let it = root.model.get(idx);
        root.host.applyWallpaper(String(it.fileName), !!it.isVideo);
    }

    // ---- theme colours a wallpaper would give ----------------------------------------------------------
    property var paletteCache: ({})
    property var palette: null            // { swatches: {accent, secondary, tertiary, surface, base, text}, schemeName }
    property bool paletteBusy: false
    readonly property string palettePath: root.localPath(root.curItem)
    readonly property var livePalette: ({ swatches: { accent: ThemeBackend.mauve, secondary: ThemeBackend.blue, tertiary: ThemeBackend.teal, surface: ThemeBackend.surface0, base: ThemeBackend.base, text: ThemeBackend.text }, schemeName: "" })
    readonly property var shownPalette: root.curInUse ? root.livePalette : root.palette
    onPalettePathChanged: if (root.showPalette) paletteDebounce.restart()
    onShowPaletteChanged: if (root.showPalette) paletteDebounce.restart()
    Timer {
        id: paletteDebounce
        interval: 160
        onTriggered: {
            let p = root.palettePath;
            if (!p || root.curInUse) { root.paletteBusy = false; return; }
            if (root.paletteCache[p]) { root.palette = root.paletteCache[p]; root.paletteBusy = false; return; }
            if (paletteProc.running) { paletteDebounce.restart(); return; }
            let t = Config.peekSetting("theme", {}) || {};
            root.paletteBusy = true;
            paletteProc.forPath = p;
            paletteProc.command = [Quickshell.env("HOME") + "/.local/bin/serp-wallpaper-preview", p, t.mode || "dark", t.schemeType || "scheme-tonal-spot"];
            paletteProc.running = true;
        }
    }
    Process {
        id: paletteProc
        property string forPath: ""
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let d = JSON.parse(text);
                    let c = root.paletteCache; c[paletteProc.forPath] = d; root.paletteCache = c;
                    if (paletteProc.forPath === root.palettePath) root.palette = d;
                } catch (e) {}
                root.paletteBusy = paletteProc.forPath !== root.palettePath;
                if (root.paletteBusy) paletteDebounce.restart();
            }
        }
        onExited: code => { if (code !== 0) root.paletteBusy = false; }
    }

    // ---- open / apply / list changes -----------------------------------------------------------------------
    property bool _wasApplying: false
    property real _applyEndedAt: 0
    Connections {
        target: root.host
        function onIsApplyingChanged() {
            if (root.host.isApplying) root._wasApplying = true;
            else if (root._wasApplying) {
                root._wasApplying = false;
                root._applyEndedAt = Date.now();
                appliedPop.restart();
                if (root.closeAfter) closeTimer.restart();
            }
        }
        function onVisibleChanged() { root.opened(); }
        function onIsReadyChanged() { if (root._startArmed && root.host.isReady) startTimer.restart(); }
        function onIsModelChangingChanged() {
            if (!root.host.isModelChanging && root.host.visible && !root.host.isApplying && Date.now() - root._applyEndedAt > 1500)
                root.playIntro(false);
        }
        function onSnapRequested(index) { root.reveal(index, false); }
    }
    Timer { id: closeTimer; interval: 250; onTriggered: root.host.dismissRequested() }

    // "Opens on": switch list once per opening, after the host has finished its own focus/filter work
    property bool _startArmed: false
    function opened() {
        if (!root.host.visible) return;
        root._startArmed = root.startIn !== "all";
        if (root._startArmed && root.host.isReady) startTimer.restart();
        root.playIntro(true);
        if (root.showPalette) paletteDebounce.restart();
    }
    Component.onCompleted: opened()
    Timer {
        id: startTimer
        interval: 300
        onTriggered: {
            if (!root._startArmed || !root.host.visible) return;
            root._startArmed = false;
            let want = root.startIn === "favorites" ? "Favorites" : "History";
            if (root.host.currentFilter !== want && root.host.currentFilter !== "Search") root.host.setFilter(want);
        }
    }

    // ---- animation clocks ------------------------------------------------------------------------------------
    // panelIn: 0 -> 1 when the picker opens. introClock: ms since the thumbnails started coming in; each
    // thumbnail fades/rises in at its own offset (see Thumb.appear), so the grid ripples in row by row.
    property real panelIn: 1
    property real introClock: 100000
    property int introTop: 0
    NumberAnimation { id: panelInAnim; target: root; property: "panelIn"; from: 0; to: 1; duration: root.dur(560); easing.type: Easing.OutQuint }
    NumberAnimation { id: introAnim; target: root; property: "introClock"; from: 0; to: 1400; duration: 1400; onFinished: root.introClock = 100000 }
    function playIntro(withPanel) {
        if (root.anim === "off") { root.panelIn = 1; root.introClock = 100000; return; }
        root.introTop = root.isStrip ? strip.indexAt(strip.contentX + 1, 1) : grid.indexAt(1, grid.contentY + 1);
        if (root.introTop < 0) root.introTop = 0;
        if (withPanel) panelInAnim.restart();
        introAnim.restart();
    }

    Shortcut { sequence: "R"; enabled: root.host.visible && !root.host.isApplying && root.host.currentFilter !== "Search"; onActivated: root.shuffle() }

    // ---- toolbar placement + grid columns for the host ----------------------------------------------------
    Binding { target: root.host; property: "contentTop"; value: panel.y + panelShift.y + root.s(20) + root.s(48) + root.host.toolbarGap }
    Binding { target: root.host; property: "gridColumns"; value: root.isStrip ? 1 : grid.columns }

    // ---- click outside the panel closes ---------------------------------------------------------------------
    MouseArea {
        anchors.fill: parent
        onClicked: root.host.dismissRequested()
    }

    // =====================================================================================================
    // shared pieces
    // =====================================================================================================

    // a thumbnail card with the ripple-in animation; used by the grid and the filmstrip
    component Thumb: Item {
        id: th
        required property int index
        required property var model
        property real cardW: width
        readonly property string fn: th.model.fileName !== undefined ? String(th.model.fileName) : ""
        readonly property int slot: Math.max(0, th.index - root.introTop)
        readonly property real appear: {
            if (root.introClock >= 100000) return 1;
            let a = Math.max(0, Math.min(1, (root.introClock - Math.min(slot, 18) * (root.anim === "subtle" ? 18 : 32)) / 300));
            return 1 - Math.pow(1 - a, 3);
        }
        opacity: th.appear
        transform: Translate { y: (1 - th.appear) * root.s(root.anim === "subtle" ? 10 : 22) }

        WallpaperStyleCard {
            id: card
            host: root.host
            x: root.s(7); y: root.s(7)
            width: th.cardW - root.s(14)
            height: Math.round(width * 9 / 16)
            itemIndex: th.index
            fileName: th.fn
            fileUrl: th.model.fileUrl !== undefined ? String(th.model.fileUrl) : ""
            posterUrl: th.model.posterUrl !== undefined ? String(th.model.posterUrl) : ""
            isVideo: !!th.model.isVideo
            bucket: th.model.bucket !== undefined ? String(th.model.bucket) : ""
            selected: th.index === root.curIdx
            clickSelects: root.clickMode === "select"
            isCurrent: root.isInUse(th.fn)
            nameText: root.niceName(th.fn)
            showName: root.names === "hover" ? (card.hovered || card.selected) : root.names === "always"
            restDim: 0.12
            animateDim: true
            scale: root.anim === "off" ? 1 : (card.hovered && !card.selected ? 1.035 : 1.0)
            Behavior on scale { NumberAnimation { duration: root.dur(220); easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
        }
    }

    // theme colours row: six swatches that morph from one wallpaper's palette to the next. Click copies the hex.
    component PaletteRow: Item {
        id: pr
        property real sw: root.s(30)
        property bool showLabel: true
        implicitHeight: prCol.implicitHeight
        implicitWidth: prCol.implicitWidth
        visible: root.showPalette && !!root.curItem && (root.palettePath !== "" || root.curInUse)
        ColumnLayout {
            id: prCol
            anchors.left: parent.left; anchors.right: parent.right
            spacing: root.s(8)
            RowLayout {
                visible: pr.showLabel
                spacing: root.s(8)
                Text {
                    text: root.curInUse ? "THEME COLOURS · NOW" : "THEME COLOURS · IF APPLIED"
                    font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(11); font.weight: Font.Bold; font.letterSpacing: root.s(1.2)
                    color: ThemeBackend.subtext0
                }
                Text {
                    visible: !root.curInUse && !!root.shownPalette && !root.paletteBusy && String(root.shownPalette.schemeName || "") !== ""
                    text: root.shownPalette ? "· " + root.shownPalette.schemeName : ""
                    font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(11); font.weight: Font.DemiBold
                    color: Qt.alpha(ThemeBackend.subtext0, 0.8)
                }
            }
            Row {
                spacing: root.s(7)
                Repeater {
                    model: [["accent", "Accent"], ["secondary", "Second accent"], ["tertiary", "Third accent"], ["surface", "Cards"], ["base", "Background"], ["text", "Text"]]
                    delegate: Rectangle {
                        id: swc
                        required property var modelData
                        required property int index
                        readonly property color target: root.shownPalette && root.shownPalette.swatches ? root.shownPalette.swatches[swc.modelData[0]] : Qt.alpha(ThemeBackend.text, 0.08)
                        width: swc.index === 0 ? pr.sw * 1.6 : pr.sw
                        height: pr.sw
                        radius: Math.min(ThemeBackend.borderRadius, root.s(9))
                        color: swc.target
                        border.width: root.s(1)
                        border.color: Qt.alpha(ThemeBackend.text, 0.14)
                        Behavior on color { ColorAnimation { duration: root.dur(420); easing.type: Easing.InOutQuad } }
                        // busy shimmer
                        opacity: root.paletteBusy && !root.curInUse ? 0.45 + 0.35 * Math.sin((shim.t + swc.index * 0.6)) : 1
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        Text {
                            anchors.centerIn: parent
                            visible: swMouse.containsMouse
                            text: copiedTip.forIdx === swc.index && copiedTip.running ? "󰄬" : "󰆏"
                            font.family: "Symbols Nerd Font"; font.pixelSize: root.s(13)
                            color: (swc.color.r * 0.299 + swc.color.g * 0.587 + swc.color.b * 0.114) > 0.55 ? "#111111" : "#f2f2f2"
                        }
                        MouseArea {
                            id: swMouse
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["wl-copy", String(swc.color).substring(0, 7)]);
                                copiedTip.forIdx = swc.index; copiedTip.restart();
                            }
                        }
                        ToolTip { visible: swMouse.containsMouse; delay: 300; text: swc.modelData[1] + "  " + String(swc.color).substring(0, 7) + (copiedTip.forIdx === swc.index && copiedTip.running ? "  · copied" : "  · click to copy") }
                    }
                }
            }
        }
    }
    QtObject { id: shim; property real t: 0 }
    NumberAnimation { target: shim; property: "t"; from: 0; to: Math.PI * 2; duration: 900; loops: Animation.Infinite; running: root.paletteBusy && root.host.visible }
    Timer { id: copiedTip; property int forIdx: -1; interval: 1200 }

    // big wallpaper view: cross-fades between wallpapers, drifts slowly (full animations), shimmers while applying
    component BigView: Rectangle {
        id: bv
        property bool showBorder: true
        radius: Math.max(ThemeBackend.borderRadius, root.s(12))
        color: Qt.alpha(ThemeBackend.crust, 0.6)
        border.width: bv.showBorder ? root.s(2) : 0
        border.color: Qt.alpha(ThemeBackend.mauve, 0.55)
        clip: true

        property bool showA: true
        property var pending: null
        readonly property string src: root.fullPath(root.curItem)
        function load() {
            let tgt = bv.showA ? imgB : imgA;
            let cur = bv.showA ? imgA : imgB;
            if (String(cur.source) === bv.src) { bv.pending = null; return; }
            bv.pending = tgt;
            if (String(tgt.source) === bv.src && tgt.status === Image.Ready) bv.showA = (tgt === imgA);
            else tgt.source = bv.src;
        }
        onSrcChanged: load()
        Component.onCompleted: { imgA.source = bv.src; }

        Item {
            id: drift
            anchors.fill: parent
            anchors.margins: bv.border.width
            property real k: 1
            scale: root.anim === "full" ? drift.k : 1
            SequentialAnimation on k {
                loops: Animation.Infinite
                running: root.anim === "full" && root.host.visible
                NumberAnimation { to: 1.06; duration: 16000; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 16000; easing.type: Easing.InOutSine }
            }
            Image {
                id: imgA
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true; cache: false; smooth: true
                sourceSize.width: Math.round(bv.width * 1.4)
                opacity: bv.showA && status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.dur(320); easing.type: Easing.InOutQuad } }
                onStatusChanged: if (status === Image.Ready && bv.pending === imgA) { bv.showA = true; bv.pending = null; }
            }
            Image {
                id: imgB
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true; cache: false; smooth: true
                sourceSize.width: Math.round(bv.width * 1.4)
                opacity: !bv.showA && status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.dur(320); easing.type: Easing.InOutQuad } }
                onStatusChanged: if (status === Image.Ready && bv.pending === imgB) { bv.showA = false; bv.pending = null; }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: imgA.status !== Image.Ready && imgB.status !== Image.Ready
            text: root.curItem ? "󰋩" : "Nothing selected"
            font.family: root.curItem ? "Symbols Nerd Font" : ThemeBackend.fontFamily
            font.pixelSize: root.s(root.curItem ? 40 : 14)
            color: Qt.alpha(ThemeBackend.text, 0.35)
        }
        // applying: a soft accent band sweeps across
        Rectangle {
            id: sweep
            visible: root.host.isApplying && root.anim !== "off"
            width: bv.width * 0.45; height: bv.height
            property real p: 0
            x: -width + (bv.width + width) * p
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.alpha(ThemeBackend.mauve, 0.35) }
                GradientStop { position: 1.0; color: "transparent" }
            }
            NumberAnimation on p { from: 0; to: 1; duration: 1100; loops: Animation.Infinite; running: sweep.visible; easing.type: Easing.InOutSine }
        }
        // applied: a tick pops in the middle
        Rectangle {
            anchors.centerIn: parent
            width: root.s(76); height: width; radius: width / 2
            color: ThemeBackend.mauve
            opacity: appliedPop.v > 0 ? Math.min(1, (1 - appliedPop.v) * 3) * (appliedPop.v < 1 ? 1 : 0) : 0
            scale: 0.6 + 0.4 * Math.min(1, appliedPop.v * 3)
            visible: opacity > 0.01
            Text { anchors.centerIn: parent; text: "󰄬"; font.family: "Symbols Nerd Font"; font.pixelSize: root.s(38); color: ThemeBackend.crust }
        }
        // "In use" ribbon
        Rectangle {
            visible: root.curInUse
            anchors.left: parent.left; anchors.top: parent.top; anchors.margins: root.s(12)
            height: root.s(26); width: inUseTxt.implicitWidth + root.s(20)
            radius: height / 2
            color: ThemeBackend.mauve
            Text { id: inUseTxt; anchors.centerIn: parent; text: "󰄬  In use"; font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(12); font.weight: Font.Bold; color: ThemeBackend.crust }
        }
        MouseArea { anchors.fill: parent; onDoubleClicked: root.applyCurrent() }
    }
    QtObject { id: appliedPop; property real v: 0; function restart() { if (root.anim !== "off") popAnim.restart(); } }
    NumberAnimation { id: popAnim; target: appliedPop; property: "v"; from: 0.001; to: 1; duration: 900; onFinished: appliedPop.v = 0 }

    component Chips: Flow {
        spacing: root.s(6)
        Repeater {
            model: root.chips()
            delegate: Rectangle {
                id: chip
                required property string modelData
                height: root.s(26); width: chipTxt.implicitWidth + root.s(18)
                radius: height / 2
                color: Qt.alpha(ThemeBackend.mauve, 0.14)
                border.width: root.s(1); border.color: Qt.alpha(ThemeBackend.mauve, 0.35)
                Text { id: chipTxt; anchors.centerIn: parent; text: chip.modelData; font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(12); font.weight: Font.DemiBold; color: ThemeBackend.text }
            }
        }
    }

    component ApplyButton: Rectangle {
        id: ab
        readonly property bool inUse: root.curInUse
        implicitHeight: root.s(46)
        implicitWidth: abRow.implicitWidth + root.s(40)
        radius: Math.min(ThemeBackend.borderRadius, root.s(12))
        opacity: root.curItem ? 1 : 0.4
        color: inUse ? Qt.alpha(ThemeBackend.mauve, 0.18) : (abMouse.containsMouse ? Qt.lighter(ThemeBackend.mauve, 1.1) : ThemeBackend.mauve)
        Behavior on color { ColorAnimation { duration: 140 } }
        scale: abMouse.pressed ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: root.dur(120) } }
        Row {
            id: abRow
            anchors.centerIn: parent
            spacing: root.s(8)
            readonly property color fg: ab.inUse ? ThemeBackend.mauve : ThemeBackend.crust
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.host.isApplying
                text: ab.inUse ? "󰄬" : (root.host.currentFilter === "Search" ? "󰇚" : "󰸉")
                font.family: "Symbols Nerd Font"; font.pixelSize: root.s(17); color: parent.fg
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.host.isApplying ? "Applying…" : ab.inUse ? "In use" : (root.host.currentFilter === "Search" ? "Download & apply" : "Apply")
                font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(15); font.weight: Font.Bold; color: parent.fg
            }
        }
        MouseArea {
            id: abMouse
            anchors.fill: parent; hoverEnabled: true
            cursorShape: ab.inUse ? Qt.ArrowCursor : Qt.PointingHandCursor
            enabled: !!root.curItem && !ab.inUse
            onClicked: root.applyCurrent()
        }
    }

    component FavButton: Rectangle {
        id: fb
        readonly property bool fav: root.isFav(root.curFile)
        visible: root.host.currentFilter !== "Search"
        implicitWidth: root.s(46); implicitHeight: root.s(46)
        radius: Math.min(ThemeBackend.borderRadius, root.s(12))
        color: fav ? Qt.alpha(ThemeBackend.mauve, 0.25) : (fbMouse.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.16) : Qt.alpha(ThemeBackend.text, 0.06))
        border.width: root.s(1); border.color: fav ? Qt.alpha(ThemeBackend.mauve, 0.6) : "transparent"
        Text {
            id: heart
            anchors.centerIn: parent
            text: fb.fav ? "󰋑" : "󰋕"
            font.family: "Symbols Nerd Font"; font.pixelSize: root.s(19); color: fb.fav ? ThemeBackend.mauve : ThemeBackend.text
        }
        // heart beat when it becomes a favourite
        onFavChanged: if (fav && root.anim !== "off") beat.restart()
        SequentialAnimation {
            id: beat
            NumberAnimation { target: heart; property: "scale"; to: 1.45; duration: 130; easing.type: Easing.OutQuad }
            NumberAnimation { target: heart; property: "scale"; to: 1.0; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 3 }
        }
        MouseArea {
            id: fbMouse
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            enabled: !!root.curItem
            onClicked: root.host.toggleFavorite(root.curFile)
        }
        ToolTip { visible: fbMouse.containsMouse; text: fb.fav ? "Remove from favourites (F)" : "Add to favourites (F)"; delay: 400 }
    }

    // =====================================================================================================
    // panel
    // =====================================================================================================
    Rectangle {
        id: panel
        width: Math.min(root.width - root.s(140), root.s(root.variant === "compact" ? 1640 : 1780))
        height: root.variant === "compact"
            ? Math.min(root.height - root.s(110), root.s(68 + 24) + stripH + root.s(86))
            : Math.min(root.height - root.s(110), root.s(1000))
        readonly property real stripH: root.s(root.thumbSize === "small" ? 120 : root.thumbSize === "large" ? 200 : 156) + root.s(14)
        x: Math.round((root.width - width) / 2)
        y: root.variant === "compact" ? root.height - height - root.s(84) : Math.round((root.height - height) / 2)
        radius: Math.max(ThemeBackend.borderRadius, root.s(14))
        color: Qt.alpha(ThemeBackend.base, 0.8)
        opacity: root.anim === "off" ? 1 : Math.min(1, root.panelIn * 1.6)
        transform: [
            Translate { id: panelShift; y: (1 - root.panelIn) * root.s(36) },
            Scale { origin.x: panel.width / 2; origin.y: panel.height / 2; xScale: 0.96 + 0.04 * root.panelIn; yScale: xScale }
        ]

        WallpaperBlur { z: -1; anchors.fill: parent; radius: panel.radius }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => w.accepted = true }   // keep clicks inside
        ShootingStars { anchors.fill: parent; scaler: root.host; settingKey: "look.wp_stars" }
        SerpOutline {
            scaler: root.host
            topLeftRadius: panel.radius; topRightRadius: panel.radius
            bottomLeftRadius: panel.radius; bottomRightRadius: panel.radius
        }

        // header: title on the left, the host's toolbar (filters, colours, search) centred, actions right
        RowLayout {
            id: header
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: root.s(24); anchors.rightMargin: root.s(20); anchors.topMargin: root.s(20)
            height: root.s(48)
            spacing: root.s(12)

            Rectangle {
                Layout.preferredWidth: root.s(40); Layout.preferredHeight: root.s(40)
                radius: Math.min(ThemeBackend.borderRadius, root.s(12))
                color: Qt.alpha(ThemeBackend.mauve, 0.18)
                border.width: root.s(1); border.color: Qt.alpha(ThemeBackend.mauve, 0.45)
                Text { anchors.centerIn: parent; text: "󰸉"; font.family: "Symbols Nerd Font"; font.pixelSize: root.s(20); color: ThemeBackend.mauve }
            }
            ColumnLayout {
                spacing: 0
                Text { text: "Wallpapers"; font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(20); font.weight: Font.Bold; color: ThemeBackend.text }
                Text {
                    readonly property string listName: ({ "Favorites": "Favourites", "History": "Recently used", "Video": "Videos", "Search": "Online search" })[root.host.currentFilter] || ""
                    readonly property int n: root.model ? root.model.count : 0
                    text: n + (n === 1 ? " wallpaper" : " wallpapers") + (listName ? " · " + listName : "")
                    font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(12); font.weight: Font.DemiBold; color: ThemeBackend.subtext0
                }
            }
            Item { Layout.fillWidth: true }
            Repeater {
                model: [
                    { icon: "󰒝", tip: "Random (R)", act: "shuffle" },
                    { icon: "󰉋", tip: "Open folder", act: "folder" },
                    { icon: "󰒓", tip: "Picker settings", act: "settings" },
                    { icon: "󰅖", tip: "Close (Esc)", act: "close" }
                ]
                delegate: Rectangle {
                    id: hb
                    required property var modelData
                    Layout.preferredWidth: root.s(38); Layout.preferredHeight: root.s(38)
                    radius: Math.min(ThemeBackend.borderRadius, root.s(11))
                    color: hbMouse.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.22) : Qt.alpha(ThemeBackend.text, 0.06)
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Text {
                        id: hbIcon
                        anchors.centerIn: parent; text: hb.modelData.icon; font.family: "Symbols Nerd Font"; font.pixelSize: root.s(17)
                        color: hbMouse.containsMouse ? ThemeBackend.mauve : ThemeBackend.text
                        rotation: hbMouse.containsMouse && root.anim !== "off" && (hb.modelData.act === "shuffle" || hb.modelData.act === "settings") ? 90 : 0
                        Behavior on rotation { NumberAnimation { duration: root.dur(260); easing.type: Easing.OutCubic } }
                    }
                    MouseArea {
                        id: hbMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (hb.modelData.act === "shuffle") root.shuffle();
                            else if (hb.modelData.act === "folder") Quickshell.execDetached(["xdg-open", root.host.srcDir]);
                            else if (hb.modelData.act === "settings") { root.host.dismissRequested(); Quickshell.execDetached(["serpantinum", "msg", "toggle", "settings", "theme_picker"]); }
                            else root.host.dismissRequested();
                        }
                    }
                    ToolTip { visible: hbMouse.containsMouse; text: hb.modelData.tip; delay: 400 }
                }
            }
        }

        // ---------------------------------------------------------------- body
        Item {
            id: body
            anchors.left: parent.left; anchors.right: parent.right
            anchors.top: header.bottom; anchors.bottom: parent.bottom
            anchors.margins: root.s(24); anchors.topMargin: root.s(20)

            // ======== STUDIO: preview column + grid ========
            RowLayout {
                anchors.fill: parent
                visible: root.variant === "studio"
                spacing: root.s(24)

                ColumnLayout {
                    id: previewCol
                    visible: root.showPreview
                    Layout.preferredWidth: Math.round(panel.width * 0.42)
                    Layout.maximumWidth: Layout.preferredWidth
                    Layout.fillHeight: true
                    spacing: root.s(14)

                    BigView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(width * 9 / 16)
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.niceName(root.curFile)
                        elide: Text.ElideRight
                        font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(20); font.weight: Font.Bold
                        color: ThemeBackend.text
                    }
                    Chips { Layout.fillWidth: true }
                    PaletteRow { Layout.fillWidth: true; Layout.topMargin: root.s(4) }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: root.s(4)
                        spacing: root.s(10)
                        ApplyButton { Layout.fillWidth: true }
                        FavButton {}
                    }

                    // recently used: one click puts it back
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: root.s(8)
                        visible: recentRep.count > 0
                        spacing: root.s(8)
                        Text { text: "RECENTLY USED"; font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(11); font.weight: Font.Bold; font.letterSpacing: root.s(1.2); color: ThemeBackend.subtext0 }
                        RowLayout {
                            id: recentRow
                            Layout.fillWidth: true
                            spacing: root.s(8)
                            // always five slots wide, so one or two recent wallpapers don't stretch to the whole
                            // column (a single one used to grow taller than the panel and push the grid out)
                            readonly property real slotW: Math.max(0, Math.floor((previewCol.Layout.preferredWidth - spacing * 4) / 5))
                            Repeater {
                                id: recentRep
                                model: {
                                    let _h = root.host.historyList, _t = root.host.targetWallName, _k = root.host.thumbLookup;
                                    let all = root.host.getHistoryItems();
                                    return all.filter(it => !root.isInUse(String(it.fileName))).slice(0, 5);
                                }
                                delegate: Rectangle {
                                    id: rc
                                    required property var modelData
                                    Layout.preferredWidth: recentRow.slotW
                                    Layout.maximumWidth: recentRow.slotW
                                    Layout.preferredHeight: Math.round(recentRow.slotW * 9 / 16)
                                    radius: Math.min(ThemeBackend.borderRadius, root.s(8))
                                    color: Qt.alpha(ThemeBackend.crust, 0.6)
                                    clip: true
                                    border.width: rcMouse.containsMouse ? root.s(2) : 0
                                    border.color: ThemeBackend.mauve
                                    scale: rcMouse.containsMouse && root.anim !== "off" ? 1.05 : 1
                                    Behavior on scale { NumberAnimation { duration: root.dur(180); easing.type: Easing.OutCubic } }
                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: rc.border.width
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize.width: Math.round(rc.width * 1.5)
                                        source: rc.modelData.isVideo ? rc.modelData.posterUrl : rc.modelData.fileUrl
                                    }
                                    MouseArea {
                                        id: rcMouse
                                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        enabled: !root.host.isApplying
                                        onClicked: {
                                            let i = root.host.indexOfDisplayed(root.host.getCleanBaseName(String(rc.modelData.fileName)));
                                            if (i >= 0) root.select(i);
                                            root.host.applyWallpaper(String(rc.modelData.fileName), !!rc.modelData.isVideo);
                                        }
                                    }
                                    ToolTip { visible: rcMouse.containsMouse; text: "Put back: " + root.niceName(rc.modelData.fileName); delay: 400 }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: (root.clickMode === "select" ? "Click to preview · double-click or Enter to apply" : "Click to apply") + "\nArrows move · F favourite · R random · Tab next list · Esc close"
                        font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(12)
                        lineHeight: 1.3
                        color: ThemeBackend.subtext0
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    GridView {
                        id: grid
                        anchors.fill: parent
                        anchors.rightMargin: root.s(10)
                        clip: true
                        readonly property real target: root.s(root.thumbSize === "small" ? 230 : root.thumbSize === "large" ? 400 : 300)
                        readonly property int columns: Math.max(1, Math.floor(width / target))
                        cellWidth: Math.floor(width / columns)
                        cellHeight: Math.round((cellWidth - root.s(14)) * 9 / 16 + root.s(14))
                        model: root.variant === "studio" ? root.model : null
                        currentIndex: root.curIdx
                        keyNavigationEnabled: false
                        highlightFollowsCurrentItem: false
                        boundsBehavior: Flickable.StopAtBounds
                        cacheBuffer: cellHeight * 2

                        SmoothWheel { flick: grid; scale: root.s(1) }

                        delegate: Thumb {
                            width: grid.cellWidth
                            height: grid.cellHeight
                        }
                    }

                    Rectangle {
                        readonly property real ratio: grid.contentHeight > 0 ? Math.min(1, grid.height / grid.contentHeight) : 1
                        visible: ratio < 0.999
                        anchors.right: parent.right
                        width: root.s(4); radius: width / 2
                        height: Math.max(root.s(30), grid.height * ratio)
                        y: (grid.contentHeight > grid.height) ? (grid.contentY - grid.originY) / (grid.contentHeight - grid.height) * (grid.height - height) : 0
                        color: Qt.alpha(ThemeBackend.mauve, 0.6)
                    }
                }
            }

            // ======== SHOWCASE: big view with details over it ========
            BigView {
                id: showcaseView
                visible: root.variant === "showcase"
                showBorder: false
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.bottom: stripBox.top; anchors.bottomMargin: root.s(16)

                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: scDetails.implicitHeight + root.s(80)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.55; color: Qt.alpha(ThemeBackend.crust, 0.72) }
                        GradientStop { position: 1.0; color: Qt.alpha(ThemeBackend.crust, 0.9) }
                    }
                }
                RowLayout {
                    id: scDetails
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    anchors.margins: root.s(24)
                    spacing: root.s(24)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: root.s(10)
                        Text {
                            Layout.fillWidth: true
                            text: root.niceName(root.curFile)
                            elide: Text.ElideRight
                            font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(28); font.weight: Font.Bold
                            color: ThemeBackend.text
                        }
                        Chips { Layout.fillWidth: true }
                    }
                    PaletteRow { Layout.alignment: Qt.AlignBottom }
                    FavButton { Layout.alignment: Qt.AlignBottom }
                    ApplyButton { Layout.alignment: Qt.AlignBottom; Layout.preferredWidth: root.s(190) }
                }
            }

            // ======== COMPACT: details bar above the strip ========
            RowLayout {
                id: compactBar
                visible: root.variant === "compact"
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                height: root.s(62)
                spacing: root.s(18)
                Rectangle {
                    Layout.preferredHeight: root.s(58); Layout.preferredWidth: Math.round(Layout.preferredHeight * 16 / 9)
                    radius: Math.min(ThemeBackend.borderRadius, root.s(8))
                    clip: true
                    color: Qt.alpha(ThemeBackend.crust, 0.6)
                    border.width: root.s(2); border.color: ThemeBackend.mauve
                    Image { anchors.fill: parent; anchors.margins: root.s(2); fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: root.s(200); source: root.variant === "compact" ? root.fullPath(root.curItem) : "" }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.s(6)
                    Text {
                        Layout.fillWidth: true
                        text: root.niceName(root.curFile)
                        elide: Text.ElideRight
                        font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(17); font.weight: Font.Bold
                        color: ThemeBackend.text
                    }
                    Chips { Layout.fillWidth: true }
                }
                PaletteRow { sw: root.s(26); showLabel: false; Layout.alignment: Qt.AlignVCenter }
                FavButton {}
                ApplyButton { Layout.preferredWidth: root.s(170) }
            }

            // ======== filmstrip (showcase + compact) ========
            Item {
                id: stripBox
                visible: root.isStrip
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                height: panel.stripH

                ListView {
                    id: strip
                    anchors.fill: parent
                    orientation: ListView.Horizontal
                    clip: true
                    model: root.isStrip ? root.model : null
                    currentIndex: root.curIdx
                    keyNavigationEnabled: false
                    highlightFollowsCurrentItem: false
                    boundsBehavior: Flickable.StopAtBounds
                    cacheBuffer: width
                    readonly property real itemW: Math.round((height - root.s(14)) * 16 / 9) + root.s(14)
                    delegate: Thumb {
                        width: strip.itemW
                        height: strip.height
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: (w) => {
                        let d = Math.abs(w.angleDelta.x) > Math.abs(w.angleDelta.y) ? w.angleDelta.x : w.angleDelta.y;
                        let from = stripScroll.running ? stripScroll.to : strip.contentX;
                        let maxX = strip.originX + Math.max(0, strip.contentWidth - strip.width);
                        let to = Math.max(strip.originX, Math.min(maxX, from - d * 0.25 * root.scrollSpeed * root.s(1)));
                        stripScroll.stop(); stripScroll.from = strip.contentX; stripScroll.to = to; stripScroll.start();
                        w.accepted = true;
                    }
                }
                NumberAnimation { id: stripScroll; target: strip; property: "contentX"; duration: 220; easing.type: Easing.OutCubic }
                // edge fades
                Rectangle {
                    anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: root.s(40)
                    visible: strip.contentX > strip.originX + 2
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.alpha(ThemeBackend.base, 0.85) } GradientStop { position: 1; color: "transparent" } }
                }
                Rectangle {
                    anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; width: root.s(40)
                    visible: strip.contentX < strip.originX + strip.contentWidth - strip.width - 2
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: Qt.alpha(ThemeBackend.base, 0.85) } }
                }
            }

            Text {
                anchors.centerIn: root.isStrip ? stripBox : parent
                visible: root.model && root.model.count === 0 && root.host.currentFilter !== "Search"
                text: root.host.currentFilter === "Favorites" ? "No favourites yet. Press F on a wallpaper to add it" : "Nothing here"
                font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(15); font.weight: Font.DemiBold
                color: ThemeBackend.subtext0
            }
        }
    }

    // keep the selected thumbnail in view when it moves by keyboard (animated)
    NumberAnimation { id: revealAnim; target: grid; property: "contentY"; duration: root.dur(260); easing.type: Easing.OutCubic }
    function reveal(idx, animate) {
        if (idx < 0) return;
        if (root.isStrip) {
            let maxX = strip.originX + Math.max(0, strip.contentWidth - strip.width);
            let to = strip.originX + idx * strip.itemW - (strip.width - strip.itemW) / 2;
            to = Math.max(strip.originX, Math.min(maxX, to));
            if (Math.abs(to - strip.contentX) < 1) return;
            stripScroll.stop();
            if (animate === false || root.anim === "off") { strip.contentX = to; return; }
            stripScroll.from = strip.contentX; stripScroll.to = to; stripScroll.start();
            return;
        }
        if (!grid.columns) return;
        let row = Math.floor(idx / grid.columns);
        let top = grid.originY + row * grid.cellHeight;
        let bottom = top + grid.cellHeight;
        let to = grid.contentY;
        if (top < grid.contentY) to = top;
        else if (bottom > grid.contentY + grid.height) to = bottom - grid.height;
        to = Math.max(grid.originY, Math.min(to, grid.originY + Math.max(0, grid.contentHeight - grid.height)));
        if (Math.abs(to - grid.contentY) < 1) return;
        revealAnim.stop();
        if (animate === false || root.anim === "off") { grid.contentY = to; return; }
        revealAnim.from = grid.contentY; revealAnim.to = to; revealAnim.start();
    }
    onCurIdxChanged: Qt.callLater(() => root.reveal(root.curIdx, true))
    onVariantChanged: Qt.callLater(() => root.reveal(root.curIdx, false))
}
