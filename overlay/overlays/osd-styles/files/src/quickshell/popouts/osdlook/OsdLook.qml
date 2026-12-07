import QtQuick
import QtQuick.Shapes
import "../../"

// osd-styles: the other designs for the on-screen display (look.osd_style in ~/.config/serp-settings/hypr.ini,
// Settings > On-Screen Display). Osd.qml keeps the logic (what is shown, the values, the hide timer) and hands
// itself in as `osd`; this only draws. `prog` is the show/hide progress, 0..1.
//   ring     a square card low in the middle of the screen with the level as an arc round the icon
//   capsule  a tall capsule at the right edge that fills from the bottom; drag or scroll it
//   line     a hairline across the top of the screen filled to the level, with a small chip under its tip
Item {
    id: lk
    property var osd
    property real prog: 0
    property string style: "ring"
    anchors.fill: parent

    readonly property bool toggle: osd.isToggleKind
    readonly property bool muted: osd.isMutedState
    readonly property real val: toggle ? (osd.isToggleActive ? 100 : 0) : Math.max(0, Math.min(100, osd.currentVal))
    readonly property color tone: muted ? ThemeBackend.overlay0 : ThemeBackend.mauve
    readonly property string label: {
        const k = osd.kind;
        if (toggle) return osd.toggleTitle;
        return k === "volume" ? "Volume" : k === "mic" ? "Microphone" : k === "brightness" ? "Brightness" : "";
    }
    readonly property string valueText: toggle ? osd.toggleStatus : (muted ? "Muted" : Math.round(val) + "%")
    readonly property Item hit: style === "capsule" ? capsule : style === "line" ? lineChip : ring
    function s(v) { return osd.s(v); }

    // the shown value eases toward the real one
    property real shown: val
    Behavior on shown { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    function step(dy) {
        if (lk.toggle) return;
        lk.osd.applySliderValue(lk.osd.currentVal + (dy > 0 ? 5 : -5));
        lk.osd.finishSliderDrag();
    }

    // ---- ring ----
    Rectangle {
        id: ring
        visible: lk.style === "ring"
        width: lk.s(184); height: lk.s(196)
        x: (lk.width - width) / 2
        y: lk.height * 0.74 - height / 2 + lk.s(24) * (1 - lk.prog)
        opacity: Math.min(1, lk.prog * 1.4)
        scale: 0.88 + 0.12 * lk.prog
        radius: lk.s(32)
        color: Qt.alpha(ThemeBackend.base, 0.94)
        border.width: 1
        border.color: Qt.alpha(ThemeBackend.mauve, 0.3)

        Shape {
            id: arc
            readonly property real d: lk.s(120)
            readonly property real w: lk.s(9)
            width: d; height: d
            anchors.horizontalCenter: parent.horizontalCenter
            y: lk.s(18)
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Qt.alpha(ThemeBackend.text, 0.1); strokeWidth: arc.w; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: arc.d / 2; centerY: arc.d / 2; radiusX: (arc.d - arc.w) / 2; radiusY: radiusX; startAngle: 135; sweepAngle: 270 }
            }
            ShapePath {
                strokeColor: lk.tone; strokeWidth: arc.w; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: arc.d / 2; centerY: arc.d / 2; radiusX: (arc.d - arc.w) / 2; radiusY: radiusX; startAngle: 135; sweepAngle: Math.max(0.1, 270 * lk.shown / 100) }
            }
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -lk.s(6)
                text: lk.osd.currentKind.icon || ""
                font.family: "Symbols Nerd Font"; font.pixelSize: lk.s(38)
                color: lk.muted ? ThemeBackend.overlay0 : ThemeBackend.text
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: lk.s(4)
                text: lk.valueText
                font.family: ThemeBackend.fontFamily; font.pixelSize: lk.s(14); font.weight: Font.Bold
                color: lk.muted ? ThemeBackend.overlay0 : ThemeBackend.mauve
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: lk.osd.triggerPrimaryAction()
                onWheel: w => lk.step(w.angleDelta.y)
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: lk.s(16)
            text: lk.label.toUpperCase()
            font.family: ThemeBackend.fontFamily; font.pixelSize: lk.s(11); font.letterSpacing: lk.s(2.5); font.weight: Font.DemiBold
            color: ThemeBackend.subtext0
        }
        HoverHandler { onHoveredChanged: { OsdController.isHovered = hovered; if (hovered) OsdController.cancelHide(); else OsdController.requestHide(); } }
    }

    // ---- capsule ----
    Rectangle {
        id: capsule
        visible: lk.style === "capsule"
        width: lk.s(56); height: lk.s(250)
        x: lk.width - width - lk.s(22) + lk.s(90) * (1 - lk.prog)
        y: (lk.height - height) / 2
        opacity: Math.min(1, lk.prog * 1.5)
        radius: width / 2
        color: Qt.alpha(ThemeBackend.base, 0.94)
        border.width: 1
        border.color: Qt.alpha(ThemeBackend.mauve, 0.3)
        clip: true
        Rectangle {   // the fill
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: lk.s(5)
            readonly property real full: capsule.height - lk.s(10)
            height: Math.max(width, full * lk.shown / 100)
            radius: width / 2
            opacity: lk.shown > 0.5 ? 1 : 0.25
            gradient: Gradient {
                GradientStop { position: 0; color: lk.muted ? ThemeBackend.surface2 : Qt.lighter(ThemeBackend.mauve, 1.15) }
                GradientStop { position: 1; color: lk.muted ? ThemeBackend.surface1 : ThemeBackend.mauve }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: lk.s(16)
            text: lk.toggle ? lk.osd.toggleStatus : (lk.muted ? "—" : String(Math.round(lk.val)))
            font.family: ThemeBackend.fontFamily; font.pixelSize: lk.s(13); font.weight: Font.Black
            color: lk.shown > 88 && !lk.muted ? ThemeBackend.crust : ThemeBackend.text
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: lk.s(16)
            text: lk.osd.currentKind.icon || ""
            font.family: "Symbols Nerd Font"; font.pixelSize: lk.s(20)
            color: lk.shown > 12 && !lk.muted ? ThemeBackend.crust : ThemeBackend.text
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: lk.toggle ? Qt.PointingHandCursor : Qt.SizeVerCursor
            hoverEnabled: true
            onEntered: { OsdController.isHovered = true; OsdController.cancelHide(); }
            onExited: { OsdController.isHovered = false; OsdController.requestHide(); }
            function at(my) { return Math.max(0, Math.min(100, (1 - (my - lk.s(5)) / (height - lk.s(10))) * 100)); }
            onPressed: m => { if (lk.toggle) lk.osd.triggerPrimaryAction(); else lk.osd.applySliderValue(at(m.y)); }
            onPositionChanged: m => { if (pressed && !lk.toggle) lk.osd.applySliderValue(at(m.y)); }
            onReleased: if (!lk.toggle) lk.osd.finishSliderDrag()
            onWheel: w => lk.step(w.angleDelta.y)
        }
    }

    // ---- line ----
    Item {
        visible: lk.style === "line"
        anchors.fill: parent
        opacity: Math.min(1, lk.prog * 1.5)
        Rectangle {   // the track and the level
            width: parent.width; height: lk.s(3)
            color: Qt.alpha(ThemeBackend.crust, 0.6)
            Rectangle {
                width: parent.width * lk.shown / 100; height: parent.height
                color: lk.tone
                Rectangle {   // a soft glow under the tip
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: lk.s(60); height: lk.s(10); radius: height / 2
                    color: Qt.alpha(lk.tone, 0.35)
                    visible: lk.shown > 1
                }
            }
        }
        Rectangle {
            id: lineChip
            readonly property real tip: parent.width * lk.shown / 100
            width: chipRow.implicitWidth + lk.s(22); height: lk.s(30)
            radius: height / 2
            x: Math.max(lk.s(8), Math.min(parent.width - width - lk.s(8), tip - width / 2))
            y: lk.s(10) - lk.s(14) * (1 - lk.prog)
            color: Qt.alpha(ThemeBackend.base, 0.94)
            border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.35)
            Row {
                id: chipRow
                anchors.centerIn: parent
                spacing: lk.s(8)
                Text { text: lk.osd.currentKind.icon || ""; font.family: "Symbols Nerd Font"; font.pixelSize: lk.s(14); color: lk.tone; anchors.verticalCenter: parent.verticalCenter }
                Text { text: lk.toggle ? lk.label + "  " + lk.valueText : lk.valueText; font.family: ThemeBackend.fontFamily; font.pixelSize: lk.s(12); font.weight: Font.Bold; color: ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: { OsdController.isHovered = true; OsdController.cancelHide(); }
                onExited: { OsdController.isHovered = false; OsdController.requestHide(); }
                onClicked: lk.osd.triggerPrimaryAction()
                onWheel: w => lk.step(w.angleDelta.y)
            }
        }
    }
}
