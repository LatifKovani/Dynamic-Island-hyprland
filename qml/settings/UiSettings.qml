pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../controlcenter/CcLayout.js" as CcLayout

// Persistent UI settings for Tide-island.
// Stored in ~/.config/tide-island/ui-settings.json - a separate file from the backend's
// userconfig.json, so nothing the backend manages is ever touched. Changing any property
// (from the settings window or by editing the file) takes effect immediately.
Singleton {
    id: root

    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/tide-island"
    readonly property string filePath: configDir + "/ui-settings.json"

    // ---- Bar & Island ----
    property alias restWidth: store.restWidth
    property alias restHeight: store.restHeight
    property alias showStatusCircle: store.showStatusCircle
    property alias circleSize: store.circleSize
    property alias circleGap: store.circleGap

    // ---- Hover behaviour ----
    property alias hoverCalendar: store.hoverCalendar
    property alias hoverControlCenter: store.hoverControlCenter
    property alias hoverCloseDelay: store.hoverCloseDelay
    property alias controlCenterCloseDelay: store.controlCenterCloseDelay
    property alias statusHoverOpenDelay: store.statusHoverOpenDelay
    property alias hoverOpenDelay: store.hoverOpenDelay
    property alias todoTimerCloseDelay: store.todoTimerCloseDelay

    // ---- Clock & Date ----
    property alias clock24h: store.clock24h
    property alias calendarDays: store.calendarDays

    // ---- Weather (control center) ----
    property alias weatherEnabled: store.weatherEnabled
    property alias weatherLocation: store.weatherLocation
    property alias weatherUnits: store.weatherUnits
    property alias weatherRefreshInterval: store.weatherRefreshInterval

    // ---- Appearance ----
    property alias themeSync: store.themeSync
    property alias pillColor: store.pillColor
    property alias pillOpacity: store.pillOpacity
    property alias restRoundness: store.restRoundness
    property alias panelRadius: store.panelRadius

    // ---- Launcher ----
    property alias launcherWidth: store.launcherWidth
    property alias launcherShowFavourites: store.launcherShowFavourites
    property alias launcherBrowseLimit: store.launcherBrowseLimit
    property alias launcherSearchLimit: store.launcherSearchLimit
    property alias launcherFavourites: store.launcherFavourites
    property alias launcherHidden: store.launcherHidden

    // ---- Settings window (where you left off) ----
    property alias settingsPage: store.settingsPage
    // [{id, y}] scroll position of each page
    property alias settingsScroll: store.settingsScroll

    // ---- Control center ----
    // ccLayout: [{id, x, y, w, h}] in grid cells, ccCols: grid columns (see CcLayout.js)
    property alias ccCols: store.ccCols
    property alias ccLayout: store.ccLayout
    property alias ccShowHeader: store.ccShowHeader

    // ---- Notifications ----
    property alias notifPopups: store.notifPopups
    property alias notifDuration: store.notifDuration
    property alias notifShowBody: store.notifShowBody
    property alias notifMaxWidth: store.notifMaxWidth
    property alias notifDnd: store.notifDnd

    // ---- Lock Screen ----
    property alias lockAnimation: store.lockAnimation
    property alias lockCapsuleWidth: store.lockCapsuleWidth
    property alias lockIconSize: store.lockIconSize
    property alias lockStartDelay: store.lockStartDelay
    property alias lockHoldDuration: store.lockHoldDuration
    property alias lockFadeOut: store.lockFadeOut

    // ---- System ----
    property alias batteryAlerts: store.batteryAlerts
    property alias batteryCriticalAlert: store.batteryCriticalAlert
    property alias batteryCriticalLevel: store.batteryCriticalLevel

    // ---- Motion ----
    property alias reduceMotion: store.reduceMotion
    property alias morphDuration: store.morphDuration
    property alias cardFadeIn: store.cardFadeIn
    property alias cardFadeOut: store.cardFadeOut
    property alias circleFade: store.circleFade
    property alias circleHoverDrop: store.circleHoverDrop
    property alias circleHoverShift: store.circleHoverShift
    property alias pillHoverDrop: store.pillHoverDrop
    property alias pillHoverScale: store.pillHoverScale
    property alias circleRecedeShift: store.circleRecedeShift
    property alias circleRecedeScale: store.circleRecedeScale

    function resetBarAndIsland() {
        store.restWidth = 124;
        store.restHeight = 34;
        store.showStatusCircle = true;
        store.circleSize = 34;
        store.circleGap = 14;
        store.hoverCalendar = true;
        store.hoverControlCenter = true;
        store.hoverCloseDelay = 400;
        store.controlCenterCloseDelay = 1000;
        store.statusHoverOpenDelay = 120;
        store.hoverOpenDelay = 1000;
        store.todoTimerCloseDelay = 400;
    }

    function resetClockAndDate() {
        store.clock24h = true;
        store.calendarDays = 5;
    }

    function resetWeather() {
        store.weatherEnabled = true;
        store.weatherLocation = "";
        store.weatherUnits = "metric";
        store.weatherRefreshInterval = 1800000;
    }

    function resetAppearance() {
        store.themeSync = true;
        store.pillColor = "#000000";
        store.pillOpacity = 100;
        store.restRoundness = 100;
        store.panelRadius = 34;
    }

    function resetLauncher() {
        store.launcherWidth = 580;
        store.launcherShowFavourites = true;
        store.launcherBrowseLimit = 10;
        store.launcherSearchLimit = 14;
        store.launcherFavourites = ["Brave", "kitty", "Spotify", "Neovim", "Visual Studio Code"];
        store.launcherHidden = ["Avahi Zeroconf Browser", "Avahi SSH Server Browser", "Avahi VNC Server Browser", "Bluetooth Adapters", "A Photo Tool (Libre)"];
    }

    function resetControlCenter() {
        store.ccCols = CcLayout.DEFAULT_COLS;
        store.ccLayout = CcLayout.defaultLayout(CcLayout.DEFAULT_COLS);
        store.ccShowHeader = true;
    }

    function resetNotifications() {
        store.notifPopups = true;
        store.notifDuration = 1250;
        store.notifShowBody = true;
        store.notifMaxWidth = 700;
        store.notifDnd = false;
    }

    function resetLockScreen() {
        store.lockAnimation = true;
        store.lockCapsuleWidth = 170;
        store.lockIconSize = 16;
        store.lockStartDelay = 420;
        store.lockHoldDuration = 600;
        store.lockFadeOut = 240;
    }

    function resetSystem() {
        store.batteryAlerts = true;
        store.batteryCriticalAlert = true;
        store.batteryCriticalLevel = 10;
    }

    function resetMotion() {
        store.reduceMotion = false;
        store.morphDuration = 400;
        store.cardFadeIn = 110;
        store.cardFadeOut = 180;
        store.circleFade = 220;
        store.circleHoverDrop = 4;
        store.circleHoverShift = 3;
        store.pillHoverDrop = 4;
        store.pillHoverScale = 1.04;
        store.circleRecedeShift = 6;
        store.circleRecedeScale = 0.88;
    }

    FileView {
        id: file
        path: root.filePath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            // first run: create the file with the defaults below
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }

        adapter: JsonAdapter {
            id: store

            property real restWidth: 124
            property real restHeight: 34
            property bool showStatusCircle: true
            property real circleSize: 34
            property real circleGap: 14

            property bool hoverCalendar: true
            property bool hoverControlCenter: true
            property int hoverCloseDelay: 400
            property int controlCenterCloseDelay: 1000
            property int statusHoverOpenDelay: 120
            property int hoverOpenDelay: 1000
            property int todoTimerCloseDelay: 400

            property bool clock24h: true
            property int calendarDays: 5

            property bool weatherEnabled: true
            property string weatherLocation: ""
            property string weatherUnits: "metric"
            property int weatherRefreshInterval: 1800000

            property bool themeSync: true
            property string pillColor: "#000000"
            property int pillOpacity: 100
            property int restRoundness: 100
            property real panelRadius: 34

            property real launcherWidth: 580
            property bool launcherShowFavourites: true
            property int launcherBrowseLimit: 10
            property int launcherSearchLimit: 14
            property var launcherFavourites: ["Brave", "kitty", "Spotify", "Neovim", "Visual Studio Code"]
            property var launcherHidden: ["Avahi Zeroconf Browser", "Avahi SSH Server Browser", "Avahi VNC Server Browser", "Bluetooth Adapters", "A Photo Tool (Libre)"]

            property string settingsPage: "bar"
            property var settingsScroll: []

            property int ccCols: 7
            property var ccLayout: [
                {
                    id: "wifi",
                    x: 0,
                    y: 0,
                    w: 3,
                    h: 1
                },
                {
                    id: "focus",
                    x: 3,
                    y: 0,
                    w: 3,
                    h: 1
                },
                {
                    id: "lock",
                    x: 6,
                    y: 0,
                    w: 1,
                    h: 1
                },
                {
                    id: "bluetooth",
                    x: 0,
                    y: 1,
                    w: 3,
                    h: 1
                },
                {
                    id: "battery",
                    x: 3,
                    y: 1,
                    w: 3,
                    h: 1
                },
                {
                    id: "nightlight",
                    x: 6,
                    y: 1,
                    w: 1,
                    h: 1
                },
                {
                    id: "sound",
                    x: 0,
                    y: 2,
                    w: 7,
                    h: 1
                },
                {
                    id: "display",
                    x: 0,
                    y: 3,
                    w: 7,
                    h: 1
                },
                {
                    id: "notifications",
                    x: 0,
                    y: 4,
                    w: 7,
                    h: 3
                }
            ]
            property bool ccShowHeader: true

            property bool notifPopups: true
            property int notifDuration: 1250
            property bool notifShowBody: true
            property real notifMaxWidth: 700
            property bool notifDnd: false

            property bool lockAnimation: true
            property real lockCapsuleWidth: 170
            property int lockIconSize: 16
            property int lockStartDelay: 420
            property int lockHoldDuration: 600
            property int lockFadeOut: 240

            property bool batteryAlerts: true
            property bool batteryCriticalAlert: true
            property int batteryCriticalLevel: 10

            property bool reduceMotion: false
            property int morphDuration: 400
            property int cardFadeIn: 110
            property int cardFadeOut: 180
            property int circleFade: 220
            property real circleHoverDrop: 4
            property real circleHoverShift: 3
            property real pillHoverDrop: 4
            property real pillHoverScale: 1.04
            property real circleRecedeShift: 6
            property real circleRecedeScale: 0.88
        }
    }
}
