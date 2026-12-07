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
    clip: true

    function s(v) { return field.scaler ? field.scaler.s(v) : Scaler.s(v); }

    property bool userOn: true
    FileView {
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: field.userOn = text().split("\n").indexOf(field.settingKey + "=false") < 0
        onLoadFailed: field.userOn = true
    }

    readonly property bool running: field.active && field.userOn && field.width > 0
    opacity: field.userOn ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 400 } }

    // faint dots that slowly brighten and dim
    Repeater {
        model: field.dotCount
        delegate: Rectangle {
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
                width: star.thick * 5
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

            SequentialAnimation {
                running: field.running
                loops: Animation.Infinite
                PauseAnimation { duration: 300 + Math.random() * 5000 }
                ScriptAction { script: star.respawn() }   // pick the path now, when the window has its size
                NumberAnimation { target: star; property: "t"; from: 0; to: 1; duration: star.duration; easing.type: Easing.InQuad }
            }
        }
    }
}
