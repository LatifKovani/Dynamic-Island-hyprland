import QtQuick
import QtQml as Qml
import Quickshell.Io
import "../common"

Item {
    id: root

    visible: false
    width: 0
    height: 0

    property bool active: false
    // the wallpaper Tide-island last applied itself (config); only a fallback
    property string wallpaperPath: ""
    property var hyprMonitor: null
    property var screenObject: null

    // What is really on this monitor's desktop, asked from awww. The config value above is only
    // updated by the wallpaper picker, so a theme switch (tide-theme) or any other tool that sets
    // the wallpaper would leave the overview showing the old picture.
    readonly property string monitorName: hyprMonitor && hyprMonitor.name ? hyprMonitor.name : (screenObject && screenObject.name ? screenObject.name : "")
    property string detectedPath: ""
    property bool detecting: false
    readonly property string sourcePath: detectedPath !== "" ? detectedPath : wallpaperPath

    readonly property real wallpaperScale: 0.18
    readonly property real cacheScaleMultiplier: 1.75
    readonly property bool ready: !detecting && (cacheLoader.item
        ? (cacheLoader.item.cacheAvailable || !cacheLoader.item.busy)
        : false)
    readonly property string effectiveSource: cacheLoader.item
        ? cacheLoader.item.effectiveSource
        : sourcePath
    readonly property int targetWidth: {
        const screenWidth = hyprMonitor ? hyprMonitor.width : (screenObject ? screenObject.width : 1920);
        const monitorScale = hyprMonitor && hyprMonitor.scale ? hyprMonitor.scale : 1;
        const workspaceWidth = Math.max(180, screenWidth * wallpaperScale / monitorScale);
        return Math.max(1, Math.round(workspaceWidth * cacheScaleMultiplier));
    }
    readonly property int targetHeight: {
        const screenHeight = hyprMonitor ? hyprMonitor.height : (screenObject ? screenObject.height : 1080);
        const monitorScale = hyprMonitor && hyprMonitor.scale ? hyprMonitor.scale : 1;
        const workspaceHeight = Math.max(120, screenHeight * wallpaperScale / monitorScale);
        return Math.max(1, Math.round(workspaceHeight * cacheScaleMultiplier));
    }

    property bool refreshPending: false
    property bool cacheBusy: false

    // `awww query` prints one line per output, e.g.
    //   : eDP-1: 1920x1080, scale: 1, currently displaying: image: /home/me/Pictures/a.jpg
    // Returns this monitor's image path, else the first output's, else "" (colour fill, no awww).
    function parseQuery(text) {
        const lines = String(text || "").split("\n");
        let first = "";
        for (let i = 0; i < lines.length; i++) {
            const m = lines[i].match(/^\s*:?\s*([^:]+):\s.*currently displaying:\s*image:\s*(.+?)\s*$/);
            if (!m)
                continue;
            if (monitorName !== "" && m[1].trim() === monitorName)
                return m[2];
            if (first === "")
                first = m[2];
        }
        return first;
    }

    function detect() {
        if (queryProcess.running)
            return;
        detecting = true;
        detectGuardTimer.restart();
        queryProcess.running = true;
    }

    onActiveChanged: {
        if (active)
            detect();
    }
    Component.onCompleted: detect()

    Process {
        id: queryProcess
        command: ["awww", "query"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const path = root.parseQuery(text);
                if (path !== "")
                    root.detectedPath = path;
                root.detecting = false;
                detectGuardTimer.stop();
            }
        }
    }
    // if awww is missing or hangs, stop waiting and use the config value
    Qml.Timer {
        id: detectGuardTimer
        interval: 800
        repeat: false
        onTriggered: root.detecting = false
    }

    function prewarm() {
        detect();
        refreshPending = true;
        keepAliveTimer.restart();

        if (cacheLoader.item) {
            cacheLoader.item.refreshNow();
            refreshPending = false;
        }
    }

    Qml.Timer {
        id: keepAliveTimer

        interval: 3000
        repeat: false
    }

    Loader {
        id: cacheLoader

        active: root.active || keepAliveTimer.running || root.cacheBusy
        asynchronous: false
        visible: false

        onLoaded: {
            if (root.refreshPending && item) {
                item.refreshNow();
                root.refreshPending = false;
            }
        }

        sourceComponent: Component {
            WallpaperThumbnailCache {
                sourcePath: root.sourcePath
                targetWidth: root.targetWidth
                targetHeight: root.targetHeight

                onBusyChanged: root.cacheBusy = busy
                Component.onCompleted: root.cacheBusy = busy
                Component.onDestruction: root.cacheBusy = false
            }
        }
    }
}
