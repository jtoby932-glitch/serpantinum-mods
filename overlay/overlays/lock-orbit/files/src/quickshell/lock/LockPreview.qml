import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../"

// lock-orbit: a lock screen preview that locks nothing. It is a normal full-screen overlay window with the
// same LockContent the real lock uses, wired to stand-ins instead of PAM: any password "unlocks", the word
// "wrong" fails, power buttons only say what they would do. Esc with nothing typed closes it.
//   quickshell -p <Shell.qml> ipc call lockpreview open ""        (the style from settings)
//   quickshell -p <Shell.qml> ipc call lockpreview open classic   (force a style)
//   quickshell -p <Shell.qml> ipc call lockpreview close
Scope {
    id: preview
    property bool shown: false
    property string style: ""

    IpcHandler {
        target: "lockpreview"
        function open(style: string): void { preview.style = style; preview.shown = false; preview.shown = true; }
        function close(): void { preview.shown = false; }
    }

    LazyLoader {
        active: preview.shown

        PanelWindow {
            id: win
            screen: {
                let want = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
                for (let i = 0; i < Quickshell.screens.length; i++) if (Quickshell.screens[i].name === want) return Quickshell.screens[i];
                return Quickshell.screens[0];
            }
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "serpantinum-lock-preview"
            color: "black"

            QtObject {
                id: mRoot
                property string freezeTimestamp: ""
                property bool staticLock: true
                property string introAnimation: "wave"
                property bool isUnlocking: false
                property int resumeRevision: 0
                property bool fingerprintAvailable: false
                function completeUnlock() { preview.shown = false; }
                function surfaceShown() {}
            }
            QtObject { id: mLock; property bool locked: true; property bool secure: true }
            QtObject { id: mPam; property bool active: false }
            QtObject { id: mProc; property bool running: false }
            QtObject {
                id: mUI
                property bool failed: false
                property bool authenticating: false
                property string statusText: "Locked"
                property string fpState: "ready"
                property int fpFailures: 0
                property int pwFailures: 0
                property bool lockedOut: false
                property bool inputActive: false
                property string passwordText: ""
                readonly property string fpLabel: "Fingerprint ready"
                function submitPassword(text) {
                    if (text.length === 0 || authenticating || lockedOut || mRoot.isUnlocking) return;
                    authenticating = true;
                    failed = false;
                    statusText = "Checking";
                    check.wrong = text === "wrong";
                    check.restart();
                }
            }
            Timer {
                id: check
                property bool wrong: false
                interval: 700
                onTriggered: {
                    mUI.authenticating = false;
                    if (check.wrong) { mUI.failed = true; mUI.statusText = "Access denied"; mUI.pwFailures++; }
                    else mRoot.isUnlocking = true;
                }
            }

            LockContent {
                id: lc
                surface: win
                root: mRoot
                rootLock: mLock
                pam: mPam
                lockUI: mUI
                suspendProcess: mProc
                reloadProcess: mProc
                poweroffProcess: mProc
                previewMode: true
                forceStyle: preview.style
                onPreviewClose: preview.shown = false
            }
        }
    }
}
