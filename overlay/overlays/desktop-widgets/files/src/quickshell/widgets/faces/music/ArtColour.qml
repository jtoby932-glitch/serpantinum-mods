import QtQuick
import "../../../"

// serp: one colour drawn from the current album art, tuned to read on a dark desktop.
// The art is sampled at 20x20; vivid pixels vote by hue, the strongest hue wins, and its
// saturation and lightness are clamped into a readable band. Grey or black-and-white art
// falls back to the theme accent. Changes glide over ~0.9 s.
Item {
    id: ac
    property string source: MprisController.artUrl || ""
    property color fallback: ThemeBackend.mauve
    property bool ok: false
    property color picked: ThemeBackend.mauve
    readonly property color color: ac.ok ? ac.picked : ac.fallback
    Behavior on picked { ColorAnimation { duration: 900; easing.type: Easing.InOutQuad } }
    width: 20; height: 20

    function analyse(d) {
        const bins = 18, w = new Array(bins).fill(0), r = new Array(bins).fill(0),
              g = new Array(bins).fill(0), b = new Array(bins).fill(0);
        let total = 0;
        for (let i = 0; i < d.length; i += 4) {
            if (d[i + 3] < 128) continue;
            const c = Qt.rgba(d[i] / 255, d[i + 1] / 255, d[i + 2] / 255, 1);
            const s = c.hsvSaturation, v = c.hsvValue;
            if (s < 0.22 || v < 0.09) continue;
            const wt = s * s * v;
            const k = Math.min(bins - 1, Math.floor(Math.max(0, c.hsvHue) * bins));
            w[k] += wt; r[k] += c.r * wt; g[k] += c.g * wt; b[k] += c.b * wt; total += wt;
        }
        if (total < 2) { ac.ok = false; return; }       // nothing vivid enough: keep the accent
        let best = 0;
        for (let k = 1; k < bins; k++) if (w[k] > w[best]) best = k;
        const c = Qt.rgba(r[best] / w[best], g[best] / w[best], b[best] / w[best], 1);
        const sat = Math.max(0.45, Math.min(0.85, c.hslSaturation));
        const lig = Math.max(0.62, Math.min(0.74, c.hslLightness));
        ac.picked = Qt.hsla(Math.max(0, c.hslHue), sat, lig, 1);
        ac.ok = true;
    }

    Canvas {
        id: cv
        anchors.fill: parent
        opacity: 0.01                 // must be "visible" to paint; never noticeable
        property string img: ""
        onImageLoaded: requestPaint()
        onPaint: {
            if (cv.img === "" || !cv.isImageLoaded(cv.img)) return;
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.drawImage(cv.img, 0, 0, width, height);
            ac.analyse(ctx.getImageData(0, 0, width, height).data);
        }
    }
    function load() {
        if (cv.img !== "" && cv.img !== ac.source) cv.unloadImage(cv.img);
        cv.img = ac.source;
        if (ac.source === "") { ac.ok = false; return; }
        if (cv.isImageLoaded(ac.source)) cv.requestPaint(); else cv.loadImage(ac.source);
    }
    onSourceChanged: load()
    Component.onCompleted: load()
}
