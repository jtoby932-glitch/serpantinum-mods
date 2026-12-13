import QtQuick
import Quickshell
import Quickshell.Io
import "reusables"
import "island"
import "widgets"
import "notifications/weather"
import "notifications/battery"
import "launcherstyles"

ShellRoot {
    id: shellRoot

    readonly property bool performanceMode: !!(Config.getSetting("general.performance", false))
    readonly property bool quickactionsEnabled: Config.getSetting("general.quickactions", true) !== false
    readonly property bool dockEnabled: Config.getSetting("dock.enabled", true) !== false
    readonly property bool bluetoothPairingAgentEnabled: Config.getSetting("network.bluetooth.pairingAgent", true) !== false

    onBluetoothPairingAgentEnabledChanged: {
        if (!bluetoothPairingAgentEnabled) btAgentRestartTimer.stop();
    }

    Connections {
        target: Quickshell
        function onReloadCompleted() { Quickshell.inhibitReloadPopup() }
        function onReloadFailed(errorString) { Quickshell.inhibitReloadPopup() }
    }

    LazyLoader {
        id: screenshotLoader
        ScreenshotOverlay {}
    }

    function ensureScreenshotOverlay() {
        if (!screenshotLoader.item) screenshotLoader.active = true;
        return screenshotLoader.item;
    }

    IpcHandler {
        target: "screenshotOverlay"

        function toggle(img: string, editMode: string, audioPrefs: string, cGeom: string, cGeomVideo: string, cMode: string, cBackend: string, targetMon: string): void {
            let overlay = ensureScreenshotOverlay();
            if (overlay) overlay.toggleOverlay(img, editMode, audioPrefs, cGeom, cGeomVideo, cMode, cBackend, targetMon);
        }

        function activate(img: string, editMode: string, audioPrefs: string, cGeom: string, cGeomVideo: string, cMode: string, cBackend: string, targetMon: string): void {
            let overlay = ensureScreenshotOverlay();
            if (overlay) overlay.activate(img, editMode, audioPrefs, cGeom, cGeomVideo, cMode, cBackend, targetMon);
        }

        function deactivate(): void {
            if (screenshotLoader.item) screenshotLoader.item.deactivate();
        }

        function colorPicker(img: string, targetMon: string): void {
            let overlay = ensureScreenshotOverlay();
            if (overlay) overlay.toggleColorPicker(img, targetMon);
        }
    }

    Main {}
    Bar {}
    Lock {}
    WidgetRedactor {}
    LockRedactor {}

    // launcher-styles: Prism / Orbit, or Serpantinum's own launcher (Classic, and the fallback)
    LauncherStyleWatch {
        id: launcherStyle
        // switching styles drops the other launcher at once; kept loaded (its 45 s idle grace) it would open too
        onClassicChanged: {
            if (launcherStyle.classic) styledLauncher.keepAlive = false;
            else classicLauncher.keepAlive = false;
        }
    }
    IdleLazyLoader {
        id: classicLauncher
        wanted: LauncherController.isVisible && launcherStyle.classic
        Launcher {}
    }
    IdleLazyLoader {
        id: styledLauncher
        wanted: LauncherController.isVisible && !launcherStyle.classic
        LauncherHost { styleWatch: launcherStyle }
    }
    IdleLazyLoader {
        wanted: ClipboardController.isVisible
        Clipboard {}
    }
    IdleLazyLoader {
        wanted: DashboardController.isVisible
        Dashboard {}
    }

    LazyLoader {
        active: PolkitService.isActive
        Polkit {}
    }
    WellbeingLimitOverlay {}
    LazyLoader {
        active: WhatsNew.isOpen
        WhatsNewPopup {}
    }
    LazyLoader {
        active: CommunityPresets.popupOpen
        PresetInstallPopup {}
    }
    PopoutManager {}

    Loader {
        active: dockEnabled
        sourceComponent: Dock {}
    }

    // island: the live shape at the top of the screen (Settings > Island, look.island_style; off by default)
    Island {}

    Idle {
        id: idleService
        Component.onCompleted: ShellRouter.registerIdle(idleService)
        Component.onDestruction: ShellRouter.unregisterIdle(idleService)
    }

    Process {
        id: btAgentProc
        running: shellRoot.bluetoothPairingAgentEnabled && !btAgentRestartTimer.running
        command: ["serpantinum-core", "bluetooth", "agent"]
        onExited: {
            if (shellRoot.bluetoothPairingAgentEnabled) btAgentRestartTimer.restart();
        }
    }

    Timer {
        id: btAgentRestartTimer
        interval: 10000
        repeat: false
    }
    Variants {
        model: performanceMode ? [] : Quickshell.screens
        delegate: WidgetLoader {
            required property var modelData
            screen: modelData
            monitorName: modelData.name
        }
    }
    Loader {
        active: !performanceMode
        sourceComponent: WallpaperEngine {}
    }
    Loader {
        active: !performanceMode && quickactionsEnabled
        sourceComponent: Floating {}
    }

    Component.onCompleted: {
        Qt.application.organization = "serpantinum";
        Qt.application.domain = "serpantinum.org";
        Qt.application.name = "serpantinum";
        FirstLaunch.checkFirstLaunch();
        SysNotif.checkBattery();
        WeatherAlerts.isQuietNow();
        GovAlerts.refresh();
        DailyPing.start();
        Updater.start();
        CommunityPresets.registerUrlHandler();
    }
}
