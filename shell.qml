import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import IslandBackend
import "qml/island"
import "qml/lock"
import "qml/settings"
import "qml/theme"

Scope {
    id: shellRoot

    readonly property bool screenRecordingActive: SystemServices.screenRecordingActive
    property bool shuttingDown: false
    property bool settingsOpen: false

    readonly property var userConfig: UserConfig

    readonly property string clipboardHelperScriptPath: {
        const candidate = Qt.resolvedUrl("scripts/cliphist-helper.sh").toString();
        return candidate.startsWith("file://")
            ? decodeURIComponent(candidate.substring(7))
            : "/usr/share/tide-island/scripts/cliphist-helper.sh";
    }

    // Keeps clipboard history recording for as long as the shell runs,
    // even while the clipboard panel is closed.
    Process {
        command: ["bash", shellRoot.clipboardHelperScriptPath, "watch"]
        running: true
    }

    // The session lock (replaces hyprlock).
    LockScreen {
        id: lockScreen
    }

    // One weather fetcher shared by every monitor's window.
    WeatherService {
        id: globalWeatherService
        weatherEnabled: UiSettings.weatherEnabled
        location: UiSettings.weatherLocation
        units: UiSettings.weatherUnits
        refreshInterval: UiSettings.weatherRefreshInterval
    }
    readonly property var weatherService: globalWeatherService

    readonly property var primaryScreen: Quickshell.primaryScreen ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    function forEachWindow(callback) {
        const windows = panelVariants.instances ? panelVariants.instances : [];
        for (let index = 0; index < windows.length; index++) {
            const window = windows[index];
            if (window)
                callback(window);
        }
    }

    function showNotificationAll(appName, summary, body) {
        shellRoot.forEachWindow(window => {
            if (window && window.showNotification)
                window.showNotification(appName, summary, body);
        });
    }

    function anyOverviewOpen() {
        const windows = panelVariants.instances ? panelVariants.instances : [];
        for (let index = 0; index < windows.length; index++) {
            const window = windows[index];
            if (window && window.overviewPhase !== "closed")
                return true;
        }
        return false;
    }

    function prepareOverviewAll() {
        shellRoot.forEachWindow(window => window.prepareOverview());
    }

    function cancelPreparedOverviewAll() {
        shellRoot.forEachWindow(window => window.cancelPreparedOverview());
    }

    function openOverviewAll() {
        shellRoot.forEachWindow(window => window.openOverview());
    }

    function closeOverviewAll() {
        shellRoot.forEachWindow(window => window.closeOverview());
    }

    function toggleOverviewAll() {
        if (shellRoot.anyOverviewOpen())
            shellRoot.closeOverviewAll();
        else
            shellRoot.openOverviewAll();
    }

    LazyLoader {
        active: shellRoot.settingsOpen

        SettingsWindow {
            screen: shellRoot.primaryScreen
            onCloseRequested: shellRoot.settingsOpen = false
        }
    }

    IpcHandler {
        target: "tide"

        function toggleSettings() {
            shellRoot.settingsOpen = !shellRoot.settingsOpen;
        }

        // Lock the session. Bind it, call it from hypridle, or run:
        //   qs ipc -p /usr/share/tide-island call tide lock
        function lock() {
            lockScreen.lock();
        }

        function toggleAppLauncher() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                const ic = window.islandContainerRef;
                if (ic.islandState === "app_launcher")
                    ic.smartRestoreState();
                else
                    ic.showAppLauncher();
            });
        }
        function showLockUnlock() {
            if (!UiSettings.lockAnimation)
                return;
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef)
                    return;
                window.islandContainerRef.showLockUnlock();
            });
        }
        function toggleWallpaperPicker() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                const ic = window.islandContainerRef;
                if (ic.islandState === "wallpaper_picker")
                    ic.smartRestoreState();
                else
                    ic.showWallpaperPicker();
            });
        }
        function toggleThemePicker() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                const ic = window.islandContainerRef;
                if (ic.islandState === "theme_picker")
                    ic.smartRestoreState();
                else
                    ic.showThemePicker();
            });
        }

        function nextTheme() {
            TideThemeService.cycle(1);
        }

        function prevTheme() {
            TideThemeService.cycle(-1);
        }

        function setTheme(id: string): void {
            TideThemeService.apply(id);
        }

        function toggleFileShelf() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                const ic = window.islandContainerRef;
                if (ic.islandState === "file_shelf")
                    ic.smartRestoreState();
                else
                    ic.showFileShelf(true);
            });
        }

        function toggleClipboardHistory() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                const ic = window.islandContainerRef;
                if (ic.islandState === "clipboard_history")
                    ic.smartRestoreState();
                else
                    ic.showClipboardHistory();
            });
        }

        function togglePowerMenu() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                const ic = window.islandContainerRef;
                if (ic.islandState === "power_menu")
                    ic.smartRestoreState();
                else
                    ic.showPowerMenu();
            });
        }

        function toggleControlCenter() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                window.islandContainerRef.handleConfiguredClickAction("toggleControlCenter");
            });
        }

        function showLyrics() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                window.islandContainerRef.showLyricsCapsule();
            });
        }

        function showCustom() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                window.islandContainerRef.showCustomCapsule();
            });
        }

        function showClock() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                window.islandContainerRef.showTimeCapsule();
            });
        }

        function togglePlayer() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                window.islandContainerRef.handleConfiguredClickAction("toggleExpandedPlayer");
            });
        }

        function toggleTodo() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                window.islandContainerRef.toggleTodo();
            });
        }

        function togglePomodoro() {
            shellRoot.forEachWindow(window => {
                if (!window || !window.islandContainerRef || window.hyprMonitor !== Hyprland.focusedMonitor)
                    return;
                window.islandContainerRef.toggleTimer();
            });
        }

    }

    IpcHandler {
        target: "overview"

        function toggle() {
            shellRoot.toggleOverviewAll();
        }

        function open() {
            shellRoot.openOverviewAll();
        }

        function close() {
            shellRoot.closeOverviewAll();
        }

        function refreshWallpaperCache() {
            shellRoot.forEachWindow(window => {
                if (window && window.prewarmWallpaperCache)
                    window.prewarmWallpaperCache();
            });
        }
    }

    GlobalShortcut {
        appid: userConfig.overviewGlobalShortcutAppid
        name: userConfig.overviewGlobalShortcutName

        onPressed: shellRoot.toggleOverviewAll()
    }

    Connections {
        target: Notifs
        function onNotificationAdded(notif) {
            if (Notifs.dndEnabled || !UiSettings.notifPopups)
                return;

            const windows = panelVariants.instances ? panelVariants.instances : [];
            for (let i = 0; i < windows.length; i++) {
                const w = windows[i];
                if (w && w.islandContainerRef) {
                    const cc = w.islandContainerRef.controlCenterRef;
                    if (cc && cc.focusEnabled)
                        return;
                    break;
                }
            }

            shellRoot.showNotificationAll(notif.appName, notif.summary, notif.body);
        }
    }
    Component.onDestruction: {
        shuttingDown = true;
    }

    Component.onCompleted: {
        SystemServices.ensureSetupComplete(Quickshell.shellDir);
        SystemServices.requestScreenRecordingSnapshot();
    }

    Variants {
        id: panelVariants

        model: Quickshell.screens

        DynamicIslandWindow {
            required property var modelData

            screen: modelData
            shellRootController: shellRoot
        }
    }
}
