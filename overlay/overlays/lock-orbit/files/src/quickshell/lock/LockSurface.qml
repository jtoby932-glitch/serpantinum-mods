import QtQuick
import QtQuick.Window
import Quickshell.Wayland

WlSessionLockSurface {
    id: lockSurface
    required property var sRoot
    required property var sRootLock
    required property var sPam
    required property var sLockUI
    required property var sSuspendProcess
    required property var sReloadProcess
    required property var sPoweroffProcess

    property int framesSwapped: 0

    Connections {
        target: lockScreen.Window.window
        enabled: lockSurface.framesSwapped < 2
        function onFrameSwapped() {
            lockSurface.framesSwapped++;
            if (lockSurface.framesSwapped === 1) lockScreen.Window.window.update();
            else lockSurface.sRoot.surfaceShown();
        }
    }

    // lock-orbit: LockContent picks the Orbit or the classic screen (look.lock_style). It is loaded by URL so
    // that any problem in it falls back to the original LockScreen below instead of breaking the lock.
    Loader {
        id: lockScreen
        anchors.fill: parent
        focus: true
        Component.onCompleted: setSource(Qt.resolvedUrl("LockContent.qml"), {
            surface: lockSurface,
            root: lockSurface.sRoot,
            rootLock: lockSurface.sRootLock,
            pam: lockSurface.sPam,
            lockUI: lockSurface.sLockUI,
            suspendProcess: lockSurface.sSuspendProcess,
            reloadProcess: lockSurface.sReloadProcess,
            poweroffProcess: lockSurface.sPoweroffProcess
        })
        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("lock-orbit: LockContent.qml failed to load, using the original lock screen");
                sourceComponent = classicFallback;
            }
        }
        onLoaded: if (item) item.forceActiveFocus()
    }
    Component {
        id: classicFallback
        LockScreen {
            surface: lockSurface
            root: lockSurface.sRoot
            rootLock: lockSurface.sRootLock
            pam: lockSurface.sPam
            lockUI: lockSurface.sLockUI
            suspendProcess: lockSurface.sSuspendProcess
            reloadProcess: lockSurface.sReloadProcess
            poweroffProcess: lockSurface.sPoweroffProcess
        }
    }
}
