// Super menu + display switcher for Serpantinum on Hyprland.
// Started by ~/.local/bin/serp-hub; controlled over IPC:
//   qs -c serp-hub ipc call hub toggle     (the Super-key menu)
//   qs -c serp-hub ipc call hub display    (straight to the display switcher)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: root

    property string view: ""     // "hub" or "display"
    property bool open: false

    Theme {
        id: themeObj
        active: root.open || switcher.open
    }

    // Alt+Tab window switcher (Switcher.qml)
    DroptermGuard {}
    Switcher {
        id: switcher
        theme: themeObj
        wasd: hub.wasd
    }

    function pickScreen() {
        const fm = Hyprland.focusedMonitor;
        const name = fm ? fm.name : "";
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++) {
            if (screens[i].name === name)
                return screens[i];
        }
        return screens.length > 0 ? screens[0] : null;
    }

    function show(v) {
        if (!open) {
            const s = pickScreen();
            if (s)
                win.screen = s;
        }
        view = v;
        open = true;
        if (v === "hub")
            hub.reset();
        else if (v === "display")
            displayView.refresh();
        keyCatcher.forceActiveFocus();
    }

    function hide() {
        // Closing while a display change is waiting for "Keep" undoes it.
        if (displayView.countdown > 0)
            displayView.revert();
        open = false;
    }

    function toggle(v) {
        if (open && view === v)
            hide();
        else
            show(v);
    }

    onOpenChanged: {
        if (!open)
            closeDelay.restart();
    }

    Timer {
        id: closeDelay
        interval: 300
    }

    IpcHandler {
        target: "hub"

        function toggle(): void {
            root.toggle("hub");
        }
        function display(): void {
            root.toggle("display");
        }
        function close(): void {
            root.hide();
        }
        function ping(): string {
            return "pong";
        }
    }

    PanelWindow {
        id: win

        visible: root.open || closeDelay.running
        color: "transparent"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "serp-hub"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // Dimmed backdrop; clicking it closes the menu.
        Rectangle {
            anchors.fill: parent
            color: "#000000"
            // Hyprland only blurs this layer while it is over 20% opaque (ignore_alpha), so on closing the backdrop
            // is held for a moment and then fades quickly: the blur leaves with the menu instead of snapping off
            // while the menu is still on screen.
            opacity: (root.open || dimHold.running) ? 0.38 : 0
            Timer { id: dimHold; interval: 170 }
            Connections {
                target: root
                function onOpenChanged() { if (!root.open) dimHold.restart(); }
            }
            Behavior on opacity {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.hide()
            }
        }

        Hub {
            id: hub
            anchors.fill: parent
            theme: themeObj
            active: root.open && root.view === "hub"
            onRequestClose: root.hide()
            onOpenDisplay: root.show("display")
        }

        Display {
            id: displayView
            anchors.centerIn: parent
            theme: themeObj
            active: root.open && root.view === "display"
            wasd: hub.wasd
            onRequestClose: root.hide()
            onBack: root.show("hub")
        }

        Item {
            id: keyCatcher
            anchors.fill: parent
            focus: true
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Escape) {
                    root.hide();
                    event.accepted = true;
                    return;
                }
                if (root.view === "hub")
                    hub.handleKey(event);
                else if (root.view === "display")
                    displayView.handleKey(event);
            }
        }
    }
}





