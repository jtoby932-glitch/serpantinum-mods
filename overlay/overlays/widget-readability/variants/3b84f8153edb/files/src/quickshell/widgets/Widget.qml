import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../"
import "../reusables/canvas/CanvasGeometry.js" as CanvasGeometry

Item {
    id: root

    property var screen: null
    property string wId: Quickshell.env("QS_WIDGET_ID") || "preview"
    property string wType: WidgetRegistry.defaultType
    property string wVariant: ""
    property string wImagePath: ""
    property real wX: 0
    property real wY: 0
    property real wWidth: 250
    property real wHeight: 120
    property real wOpacity: 1.0
    property real wRotation: 0

    property var customProps: ({})

    readonly property Item inputTarget: (faceLoader.item && faceLoader.item.inputPassthrough === true)
        ? (faceLoader.item.inputItem ? faceLoader.item.inputItem : null)
        : root
    readonly property Region inputMaskRegion: Region {
        item: root.visible ? root.inputTarget : null
    }

    readonly property real auraMargin: 14   // widget-readability: room for the halo (was 8)

    readonly property bool isSelected: typeof DesktopMenuController !== "undefined"
        && DesktopMenuController.isVisible
        && DesktopMenuController.mode === "widget"
        && DesktopMenuController.targetWidgetId === String(root.wId)
        && (!DesktopMenuController.screen || !root.screen || !DesktopMenuController.screen.name || !root.screen.name || DesktopMenuController.screen.name === root.screen.name)

    function applyVariantAndCustomProps() {
        let it = faceLoader.item;
        if (!it) return;
        let vProps = WidgetRegistry.variantProps(root.wType, root.wVariant);
        if (vProps) CanvasGeometry.applyCustomProps(it, vProps);
        CanvasGeometry.applyCustomProps(it, root.customProps);
    }

    onCustomPropsChanged: applyVariantAndCustomProps()
    onWVariantChanged: {
        applyVariantAndCustomProps();
        updateEffectiveSize();
    }

    property bool isRedacting: false
    property bool initialized: false

    property bool wantsKeyboardFocus: false
    readonly property bool effectiveKeyboardFocus: wantsKeyboardFocus || (faceLoader.item && faceLoader.item.wantsKeyboardFocus === true) || false

    property real animX: wX
    property real animY: wY
    Behavior on animX {
        enabled: root.initialized && !root.isRedacting
        NumberAnimation {
            duration: 400
            easing.type: Easing.OutCubic
        }
    }
    Behavior on animY {
        enabled: root.initialized && !root.isRedacting
        NumberAnimation {
            duration: 400
            easing.type: Easing.OutCubic
        }
    }

    property real effectiveWidth: wWidth
    property real effectiveHeight: wHeight

    onWWidthChanged: updateEffectiveSize()
    onWHeightChanged: updateEffectiveSize()
    onWTypeChanged: updateEffectiveSize()

    readonly property real footprintWidth: width - (root.auraMargin * 2)
    readonly property real footprintHeight: height - (root.auraMargin * 2)
    readonly property real placedX: (root.screen && root.screen.width > 0) ? Math.max(Math.min(animX, 0), Math.min(animX, root.screen.width - footprintWidth)) : animX
    readonly property real placedY: (root.screen && root.screen.height > 0) ? Math.max(Math.min(animY, 0), Math.min(animY, root.screen.height - footprintHeight)) : animY

    x: placedX - root.auraMargin
    y: placedY - root.auraMargin

    width: ((Math.round(wRotation || 0) % 180 === 0) ? effectiveWidth : effectiveHeight) + (root.auraMargin * 2)
    height: ((Math.round(wRotation || 0) % 180 === 0) ? effectiveHeight : effectiveWidth) + (root.auraMargin * 2)

    property bool _destroyed: false

    Component.onCompleted: {
        Qt.callLater(() => {
            if (!root._destroyed) root.initialized = true;
        });
    }

    Component.onDestruction: {
        _destroyed = true;
        visible = false;
        faceLoader.active = false;
        faceLoader.source = "";
    }

    function updateEffectiveSize() {
        if (!faceLoader.item) {
            root.effectiveWidth = root.wWidth;
            root.effectiveHeight = root.wHeight;
            return;
        }
        let clamped = CanvasGeometry.clampResize(faceLoader.item, root.wWidth, root.wHeight, 0, 0, true);
        root.effectiveWidth = clamped.w;
        root.effectiveHeight = clamped.h;
    }

    // widget-readability: a soft dark halo hugging the widget's text and bars, so they stay readable
    // on any wallpaper. Strength comes from look.widget_halo in ~/.config/serp-settings/hypr.ini
    // (Settings > Theme > Wallpaper colours): auto (default) reads how bright the wallpaper is behind
    // this widget from ~/.cache/serp-settings/wallpaper-grid.json (written by serp-colour).
    property string _haloMode: "auto"
    property var _grid: null
    FileView {
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let m = text().match(/^look\.widget_halo=(auto|off|subtle|strong)$/m);
            root._haloMode = m ? m[1] : "auto";
        }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.cache/serp-settings/wallpaper-grid.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root._grid = JSON.parse(text()); } catch (e) { root._grid = null; } }
        onLoadFailed: root._grid = null
    }
    // What is behind the widget, measured against the colour the widget draws with (the accent).
    // Uses real contrast (WCAG relative luminance), so a red wallpaper behind a pink accent counts as
    // poor contrast even though red is "dark".
    function _lin(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }
    function _relLum(r, g, b) { return 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b); }
    readonly property var _behind: {
        let g = root._grid;
        let sw = root.screen ? root.screen.width : 0, sh = root.screen ? root.screen.height : 0;
        if (!g || !g.rgb || sw <= 0 || sh <= 0) return null;
        let acc = ThemeBackend.mauve, la = root._relLum(acc.r, acc.g, acc.b);
        let x0 = Math.max(0, Math.floor(root.placedX / sw * g.w)), x1 = Math.min(g.w - 1, Math.floor((root.placedX + root.footprintWidth) / sw * g.w));
        let y0 = Math.max(0, Math.floor(root.placedY / sh * g.h)), y1 = Math.min(g.h - 1, Math.floor((root.placedY + root.footprintHeight) / sh * g.h));
        let n = 0, r = 0, gg = 0, b = 0, sumL = 0, sumC = 0, minC = 99;
        for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
            let i = (y * g.w + x) * 3, cr = g.rgb[i], cg = g.rgb[i + 1], cb = g.rgb[i + 2];
            let lb = root._relLum(cr, cg, cb), con = (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
            r += cr; gg += cg; b += cb; sumL += lb; sumC += con; minC = Math.min(minC, con); n++;
        }
        if (!n) return null;
        return { r: r / n, g: gg / n, b: b / n, lum: sumL / n, contrast: (sumC / n + minC) / 2 };
    }
    // Widgets with their own card (music, wellbeing, weather...) are readable already, and photos and
    // album covers must never be recoloured: those only get a soft shadow. Colour lifting/darkening is
    // for bare text-and-bar widgets drawn straight on the wallpaper (clock, visualiser, floating lyrics).
    readonly property bool _carded: (!!faceLoader.item && faceLoader.item.surfaceOpacity !== undefined && root.wOpacity > 0.3)
        || (["time", "clock", "visualizer", "text", "timer"].indexOf(root.wType) < 0
            && String(faceLoader.source).indexOf("LyricsSimple") < 0)   // floating lyrics: text only
    // Over a light area (pastel, white) light text can't win: it turns into a deep shade of the accent.
    readonly property bool haloInverted: !root._carded && root._haloMode !== "off" && !!root._behind && root._behind.lum > 0.5
    // 0 = nothing .. 1 = full. Auto: how far the accent is from readable (contrast 4.5) on what's behind it.
    readonly property real haloStrength: {
        switch (root._haloMode) {
        case "off": return 0;
        case "subtle": return 0.3;
        case "strong": return 1;
        }
        let bh = root._behind;
        if (!bh) return 0.3;
        if (root._carded) return 0.2 + 0.8 * Math.max(0, Math.min(1, (bh.lum - 0.08) / 0.4));
        return 0.15 + 0.85 * Math.max(0, Math.min(1, (4.5 - bh.contrast) / 3.0));
    }
    // shadow in the wallpaper's own colour: a deep version of it (or a light one behind dark text), not grey
    readonly property color _haloColor: {
        let bh = root._behind;
        if (!bh) return root.haloInverted ? "white" : "black";
        if (root.haloInverted) return Qt.rgba(0.55 + 0.45 * bh.r, 0.55 + 0.45 * bh.g, 0.55 + 0.45 * bh.b, 1);
        return Qt.rgba(bh.r * 0.15, bh.g * 0.15, bh.b * 0.15, 1);
    }

    // widget-readability: faces that can adapt (the visualiser) learn when they sit on a light area
    Binding {
        target: faceLoader.item
        property: "onLight"
        value: root.haloInverted
        when: !!faceLoader.item && faceLoader.item.onLight !== undefined
    }

    Loader {
        id: faceLoader
        visible: root.visible
        layer.enabled: root.haloStrength > 0.01
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: root._haloColor
            shadowOpacity: root._carded ? Math.min(0.55, 0.25 + 0.4 * root.haloStrength)
                : root.haloInverted ? 0.15 + 0.15 * root.haloStrength
                : Math.min(1, 0.35 + 0.65 * root.haloStrength)
            shadowBlur: root.haloInverted ? 0.7 : 0.45 + 0.35 * root.haloStrength
            blurMax: 20            // stays inside the window's aura margin
            // light text: lifted toward white; dark text: a deep shade of the same accent (hue kept)
            brightness: root._carded ? 0 : root.haloInverted ? -(0.32 + 0.18 * root.haloStrength) : 0.45 * root.haloStrength
            saturation: root._carded ? 0 : root.haloInverted ? 0.6 * root.haloStrength : -0.35 * root.haloStrength
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }
        source: WidgetRegistry.faceFile(root.wType, root.wVariant)
        width: root.effectiveWidth
        height: root.effectiveHeight
        anchors.centerIn: parent
        rotation: root.wRotation || 0
        opacity: (item && item.surfaceOpacity !== undefined) ? 1.0 : root.wOpacity
        Behavior on opacity { enabled: root.initialized && !root.isRedacting; NumberAnimation { duration: 150 } }
        Behavior on rotation { enabled: root.initialized && !root.isRedacting; NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
        onLoaded: {
            if (item) {
                try {
                    item.visible = Qt.binding(() => root.visible);
                    if (item.widgetId !== undefined) {
                        item.widgetId = Qt.binding(() => String(root.wId));
                    }
                    if (item.imagePath !== undefined) {
                        item.imagePath = Qt.binding(() => root.wImagePath);
                    }
                    if (item.surfaceOpacity !== undefined) {
                        item.surfaceOpacity = Qt.binding(() => root.wOpacity);
                    }
                } catch (e) {}
            }
            root.applyVariantAndCustomProps();
            root.updateEffectiveSize();
        }
    }

    property bool auraActive: false
    onIsSelectedChanged: {
        if (isSelected) auraActive = true;
    }

    Loader {
        id: auraLoader
        active: root.isSelected || root.auraActive
        width: faceLoader.width + (root.auraMargin * 2)
        height: faceLoader.height + (root.auraMargin * 2)
        anchors.centerIn: faceLoader
        rotation: faceLoader.rotation

        sourceComponent: Component {
            Item {
                id: auraContainer
                anchors.fill: parent
                visible: opacity > 0.001
                opacity: root.isSelected ? 1.0 : 0.0

                onOpacityChanged: {
                    if (!root.isSelected && opacity <= 0.001) {
                        Qt.callLater(() => {
                            if (!root._destroyed && !root.isSelected) root.auraActive = false;
                        });
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutQuad
                    }
                }

                SelectionOutline {
                    anchors.fill: parent
                    running: root.isSelected && auraContainer.opacity > 0.001
                }
            }
        }
    }

    MouseArea {
        id: widgetMenuArea
        anchors.fill: parent
        acceptedButtons: Qt.RightButton | (DesktopMenuController.isVisible ? Qt.LeftButton : 0)
        enabled: !root.isRedacting
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                DesktopMenuController.toggle(root.screen, (root.placedX - root.auraMargin) + mouse.x, (root.placedY - root.auraMargin) + mouse.y, "widget", root.wId);
            } else {
                DesktopMenuController.hide();
            }
        }
    }
}
