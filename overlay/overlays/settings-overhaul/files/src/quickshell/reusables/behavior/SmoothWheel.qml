import QtQuick

// settings-overhaul: quick, smooth mouse-wheel scrolling for a Flickable or ListView.
// Use inside the list: SmoothWheel { flick: myList }. The list's own wheel handling is switched off
// (it grabs wheel events before any handler sees them).
// On Wayland a wheel arrives labelled as a touchpad with a 15px pixelDelta, so wheel vs touchpad is
// told apart by scroll phase: touchpads send begin/update/end, a wheel sends none.
WheelHandler {
    id: h
    property Flickable flick: null
    property real stepPx: 60              // one notch at speed 1, before the speed multiplier
    property real speed: {                // from the settings window (System > This window > Scroll speed)
        let p = h.flick;
        while (p) {
            if (p.scrollSpeed !== undefined) return p.scrollSpeed;
            p = p.parent;
        }
        return 4;
    }
    property real scale: 1                // pass the window's s(1) for HiDPI
    property real _to: 0

    parent: flick
    target: null
    acceptedDevices: PointerDevice.AllDevices
    enabled: !!flick && flick.contentHeight > flick.height + 1

    readonly property NumberAnimation _anim: NumberAnimation {
        target: h.flick
        property: "contentY"
        duration: 320
        easing.type: Easing.OutQuint
    }

    function scrollBy(dy, animate) {
        const f = h.flick;
        const lo = f.originY, hi = f.originY + Math.max(0, f.contentHeight - f.height);
        const from = h._anim.running ? h._to : f.contentY;
        h._to = Math.max(lo, Math.min(hi, from + dy));
        h._anim.stop();
        if (animate) {
            h._anim.from = f.contentY;
            h._anim.to = h._to;
            h._anim.start();
        } else {
            f.contentY = h._to;
        }
    }

    onWheel: event => {
        if (event.angleDelta.y !== 0 && event.phase === Qt.NoScrollPhase) {
            // never more than ~60% of the visible height per notch, so short lists don't jump past items
            const notch = Math.min(h.stepPx * h.scale * h.speed, h.flick.height * 0.6);
            h.scrollBy(-event.angleDelta.y / 120 * notch, true);
        } else {
            h.scrollBy(-event.pixelDelta.y * Math.max(1, h.speed * 0.75), false);
        }
        event.accepted = true;
    }

    Component.onCompleted: if (flick) flick.interactive = false
}
