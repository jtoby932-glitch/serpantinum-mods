import QtQuick
import Quickshell
import Quickshell.Io
import "../../"

// settings-overhaul / popup-restyle: shooting stars and faint twinkling dots behind a window's content.
// Off when ~/.config/serp-settings/hypr.ini has <settingKey>=false (System page switches):
// look.shooting_stars for the settings window, look.popup_stars for the popups.
// Animations only run while the window is visible.
Item {
    id: field
    property var scaler: null           // the popup, for s()
    // only animate while the window showing it is open (popups stay loaded when hidden)
    property bool active: visible && Window.window !== null && Window.window.visible
    property string settingKey: "look.shooting_stars"
    // star colour: white tinted with the wallpaper accent
    readonly property color tint: Qt.tint("white", Qt.alpha(ThemeBackend.mauve, 0.5))
    // about one star per 150k px² (the settings window gets 9); fixed once the window has its size
    property int starCount: Math.max(2, Math.min(9, Math.round(field.width * field.height / 150000)))
    property int dotCount: Math.max(8, Math.min(44, Math.round(field.width * field.height / 31000)))
    readonly property bool atmospheric: settingKey === "look.shooting_stars"
    clip: true

    function s(v) { return field.scaler ? field.scaler.s(v) : Scaler.s(v); }

    signal resetMeteors()
    property bool userOn: true
    property bool auroraOn: true
    FileView {
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            field.resetMeteors();
            const lines = text().split("\n");
            field.userOn = lines.indexOf(field.settingKey + "=false") < 0;
            field.auroraOn = lines.indexOf("look.settings_aurora=false") < 0;
        }
        onLoadFailed: { field.userOn = true; field.auroraOn = true; }
    }

    readonly property bool running: field.active && field.userOn && field.width > 0
    readonly property bool auroraRunning: field.active && field.atmospheric && field.auroraOn && field.width > 0

    // Settings-only aurora: paint soft light once, animate its scene-graph transform.
    // No input handlers; all controls retain their original hit targets.
    Item {
        anchors.fill: parent
        visible: field.atmospheric
        opacity: field.auroraOn ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
        Canvas {
            id: aurora
            width: parent.width * 1.35
            height: parent.height * 1.35
            x: -parent.width * 0.175 + drift * field.s(70)
            y: -parent.height * 0.175 - drift * field.s(35)
            property real drift: -1
            property color accent: ThemeBackend.mauve
            property color companion: ThemeBackend.blue
            onAccentChanged: requestPaint()
            onCompanionChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                let ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                function glow(cx, cy, radius, colour, strength) {
                    if (!(radius > 0) || !isFinite(cx) || !isFinite(cy)) return;   // not laid out yet
                    let g = ctx.createRadialGradient(cx, cy, 0, cx, cy, radius);
                    g.addColorStop(0, Qt.alpha(colour, strength));
                    g.addColorStop(0.4, Qt.alpha(colour, strength * 0.55));
                    g.addColorStop(1, Qt.alpha(colour, 0));
                    ctx.fillStyle = g;
                    ctx.fillRect(0, 0, width, height);
                }
                glow(width * 0.28, height * 0.24, width * 0.45, accent, 0.30);
                glow(width * 0.83, height * 0.72, width * 0.40, companion, 0.24);
                glow(width * 0.57, height * 0.48, width * 0.25, accent, 0.10);
            }
            SequentialAnimation on drift {
                running: field.auroraRunning
                loops: Animation.Infinite
                NumberAnimation { from: -1; to: 1; duration: 14000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1; to: -1; duration: 14000; easing.type: Easing.InOutSine }
            }
            SequentialAnimation on opacity {
                running: field.auroraRunning
                loops: Animation.Infinite
                NumberAnimation { from: 0.65; to: 1; duration: 8000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1; to: 0.65; duration: 8000; easing.type: Easing.InOutSine }
            }
        }
    }

    // faint dots that slowly brighten and dim
    Repeater {
        model: field.atmospheric ? field.dotCount * 2 : field.dotCount
        delegate: Rectangle {
            visible: field.userOn
            readonly property real size: field.s(Math.random() < 0.18 ? 2.2 : 1.4)
            x: Math.random() * field.width
            y: Math.random() * field.height
            width: size
            height: size
            radius: size / 2
            color: field.tint
            opacity: 0.1
            SequentialAnimation on opacity {
                running: field.running
                loops: Animation.Infinite
                PauseAnimation { duration: Math.random() * 4000 }
                NumberAnimation { to: 0.2 + Math.random() * 0.45; duration: 1600 + Math.random() * 2000; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.06; duration: 1600 + Math.random() * 2000; easing.type: Easing.InOutSine }
            }
        }
    }

    // shooting stars: a bright head falling down and to the left, a fading tail behind it
    Repeater {
        model: field.starCount
        delegate: Item {
            id: star
            visible: field.running && flight.running
            property real t: 1                      // 0..1 along the path (1 = hidden until the first fall)
            property real startX: 0
            property real tail: 0
            property real duration: 3000
            property real thick: 1.5
            readonly property real slope: 0.36     // sideways drift per unit fallen
            readonly property real travel: field.height + field.s(200)

            function respawn() {
                star.startX = field.s(40) + Math.random() * (field.width + field.s(260));
                star.tail = field.s(70 + Math.random() * 160);
                star.duration = 2600 + Math.random() * 3400;
                star.thick = field.s(1.2 + Math.random() * 1.3);
            }

            x: startX - slope * t * travel
            y: -field.s(80) + t * travel
            opacity: (t < 0.1 ? t / 0.1 : (t > 0.7 ? Math.max(0, (1 - t) / 0.3) : 1)) * 0.9

            Rectangle {                              // tail, pointing back up the path
                width: star.thick
                height: star.tail
                x: -width / 2
                y: -height
                radius: width / 2
                transformOrigin: Item.Bottom
                rotation: Math.atan(star.slope) * 180 / Math.PI
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha(field.tint, 0) }
                    GradientStop { position: 1.0; color: Qt.alpha(field.tint, 0.8) }
                }
            }
            Rectangle {                              // glow
                width: star.thick * (field.atmospheric ? 9 : 5)
                height: width
                x: -width / 2
                y: -height / 2
                radius: width / 2
                color: Qt.alpha(field.tint, 0.16)
            }
            Rectangle {                              // head
                width: star.thick * 2
                height: width
                x: -width / 2
                y: -height / 2
                radius: width / 2
                color: field.tint
            }

            Connections {
                target: field
                function onRunningChanged() {
                    if (field.running) flight.start();
                    else flight.stop();
                }
                function onResetMeteors() {
                    flight.stop();
                    star.t = 1;
                    if (field.running) flight.start();
                }
            }
            SequentialAnimation {
                id: flight
                Component.onCompleted: { if (field.running) start(); }
                onStopped: star.t = 1
                loops: Animation.Infinite
                // Clear the previous position before waiting for a new meteor.
                ScriptAction { script: star.t = 1 }
                PauseAnimation { duration: 300 + Math.random() * 5000 }
                ScriptAction { script: star.respawn() }   // pick the path now, when the window has its size
                NumberAnimation { target: star; property: "t"; from: 0; to: 1; duration: star.duration; easing.type: Easing.InQuad }
            }
        }
    }
}
