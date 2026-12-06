import QtQuick
import "../theme"
import QtQml as Qml
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import IslandBackend
import Quickshell.Widgets
import "../connectivity"
import "../island"
import "CcLayout.js" as CcLayout

Item {
    id: controlCenter

    readonly property var userConfig: UserConfig

    signal weatherRequested
    signal closeRequested
    signal calendarRequested

    property var weatherService: null
    property bool showCondition: false
    property string iconFontFamily: userConfig.iconFontFamily
    property string textFontFamily: userConfig.textFontFamily
    property string heroFontFamily: userConfig.heroFontFamily

    scale: showCondition ? 1.0 : 0.12
    transformOrigin: Item.Top
    Behavior on scale {
        NumberAnimation {
            duration: 400
            easing.type: Easing.OutQuint
        }
    }

    property string currentTime: "00:00"
    property string currentDateLabel: ""
    property int batteryCapacity: 0
    property bool isCharging: false
    property real volumeLevel: -1
    property real brightnessLevel: -1
    property int sliderIntroDelay: 400
    property int currentWorkspace: 1
    property string currentTrack: ""
    property string currentArtist: ""

    property real localVolume: 0.5
    property real localBrightness: 0.5
    property real displayedVolume: 0.5
    property real displayedBrightness: 0.5
    property real pendingVolume: 0.5
    property real pendingBrightness: 0.5
    property real lastAppliedVolume: -1
    property real lastAppliedBrightness: -1
    property bool brightnessSetterRunning: false
    property bool volumeSetterRunning: false
    property bool sliderIntroPending: false
    property bool wifiPanelOpen: false
    property bool bluetoothPanelOpen: false
    property bool batteryDrawerOpen: false
    property bool batteryDrawerDragging: false
    property real batteryDrawerProgress: 0
    property bool batteryDrawerSettling: false
    readonly property bool batteryDrawerMoving: false
    property bool batteryModeBusy: false
    property bool batteryModeStateRunning: false
    property bool batteryModeSetterRunning: false
    property bool batteryModeSliderDragging: false
    property bool batteryTlpAvailable: false
    property bool batteryTlpChecked: false
    property int batteryModeIndex: 1
    property int batteryModeAppliedIndex: 1
    property int batteryModePendingIndex: 1
    property real batteryModeDragOffset: 0
    property string batteryModeInfoMessage: ""
    property string batteryModeError: ""
    property string batteryModeLastCommandOutput: ""
    property int batteryModeRefreshPollsRemaining: 0
    // "" = main view, "display" / "sound" = detail page inside the capsule
    property string subPage: ""
    readonly property bool subPageOpen: subPage !== ""
    readonly property real subPageContentHeight: 432
    property bool nightLightEnabled: false
    property bool nightLightBusy: false
    property int nightLightTemperature: 4500
    property bool focusEnabled: false
    property bool focusBusy: false
    property var notificationHistory: []
    // grid layout from the settings page: [{id, x, y, w, h}] in cells (see CcLayout.js)
    property var layoutItems: []
    property int layoutCols: 7
    property bool layoutShowHeader: true
    property string wifiLocalInfoMessage: ""
    property string wifiLocalError: ""
    property string wifiPendingPasswordSsid: ""
    property string wifiPendingPasswordValue: ""
    property string bluetoothInfoMessage: ""
    property string bluetoothError: ""
    property string bluetoothPairAndConnectPath: ""
    property string bluetoothPendingSecretValue: ""

    readonly property var wifiController: WifiController
    readonly property var bluetoothPairingAgent: BluetoothPairingAgent
    readonly property var wifiNetworks: wifiController ? wifiController.networks : null

    signal requestNotification(string appName, string summary, string body)
    signal focusToggleRequested(bool enabled)
    signal notificationClearRequested
    signal notificationDismissRequested(var notif)
    signal sliderActivityChanged

    // true while a finger / button is held on the brightness or volume slider
    readonly property bool subPageSliderPressed: !!((displayLoader.item && displayLoader.item.sliderPressed) || (soundLoader.item && soundLoader.item.sliderPressed))
    readonly property bool sliderActive: brightnessCard.pressed || volumeCard.pressed || subPageSliderPressed
    onSliderActiveChanged: sliderActivityChanged()

    readonly property real sliderKnobSize: 24
    readonly property color panelColor: StyleTokens.panel
    readonly property color moduleColor: TideTheme.card
    readonly property color moduleHover: TideTheme.cardHover
    readonly property color trackColor: TideTheme.track
    readonly property color textPrimary: TideTheme.fg
    readonly property color textSecondary: TideTheme.fgA(0.65)
    readonly property color cardAccent: TideTheme.accent
    readonly property color cardAccentPressed: Qt.darker(TideTheme.accent, 1.15)
    readonly property color cardFillActive: StyleTokens.cardFillActive
    readonly property color cardFillHover: StyleTokens.cardFillHover
    readonly property color buttonFill: StyleTokens.buttonFill
    readonly property color buttonFillHover: StyleTokens.buttonFillHover
    readonly property color buttonFillPressed: StyleTokens.buttonFillPressed
    readonly property string wifiGlyph: "\uf1eb"
    readonly property string bluetoothGlyph: "\uf294"
    readonly property string chargingIconGlyph: "\uf0e7"
    readonly property string brightnessIconGlyph: "\u{F00DF}"
    readonly property string volumeIconGlyph: "\u{F057E}"
    readonly property string lockGlyph: "\uf023"
    readonly property string nightLightGlyph: "\uf185"
    readonly property string focusGlyph: "\uf186"
    readonly property var batteryModeGlyphs: ["\uf0e7", "\uf241", "\uf4a4"]
    readonly property real batteryDrawerHandleHeight: 20
    readonly property real batteryDrawerContentGap: 8
    readonly property real batteryModeCardHeight: 80
    readonly property real toggleCardHeight: 80
    readonly property real toggleCardGap: 8
    readonly property real batteryDrawerContentHeight: batteryModeCardHeight + toggleCardGap + toggleCardHeight
    readonly property real controlCenterExtraHeight: 12 + batteryDrawerHandleHeight + batteryDrawerProgress * (batteryDrawerContentGap + batteryDrawerContentHeight)
    readonly property real controlCenterMaximumExtraHeight: 12 + batteryDrawerHandleHeight + batteryDrawerContentGap + batteryDrawerContentHeight
    readonly property bool bluetoothAvailable: !!bluetoothAdapter
    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property var bluetoothDeviceValues: bluetoothAdapter ? bluetoothAdapter.devices.values : []
    readonly property bool wifiSupported: wifiController ? wifiController.supported : false
    readonly property bool wifiReadOnly: wifiController ? wifiController.readOnly : true
    readonly property bool wifiAvailable: wifiController ? wifiController.available : false
    readonly property bool wifiEnabled: wifiController ? wifiController.enabled : false
    readonly property bool wifiBusy: wifiController ? wifiController.busy : false
    readonly property bool wifiListRunning: wifiController ? wifiController.scanning : false
    readonly property string wifiCurrentSsid: wifiController ? wifiController.currentSsid : ""
    readonly property string wifiInfoMessage: wifiLocalInfoMessage.length > 0 ? wifiLocalInfoMessage : (wifiController ? wifiController.infoMessage : "")
    readonly property string wifiError: wifiLocalError.length > 0 ? wifiLocalError : (wifiController ? wifiController.errorMessage : "")
    readonly property string wifiUnsupportedReason: wifiController ? wifiController.unsupportedReason : ""
    readonly property string wifiAvailabilityMessage: {
        if (wifiUnsupportedReason.length > 0)
            return wifiUnsupportedReason;
        if (wifiSupported && !wifiAvailable)
            return "No Wi-Fi device is available.";
        return "";
    }
    readonly property bool bluetoothEnabled: bluetoothAdapter ? bluetoothAdapter.enabled : false
    readonly property bool bluetoothBusy: bluetoothAdapter ? bluetoothAdapter.state === BluetoothAdapterState.Enabling || bluetoothAdapter.state === BluetoothAdapterState.Disabling : false
    readonly property bool bluetoothPairingActive: bluetoothPairingAgent ? bluetoothPairingAgent.requestActive : false
    readonly property bool bluetoothPairingRequiresInput: bluetoothPairingAgent ? bluetoothPairingAgent.requestRequiresInput : false
    readonly property bool bluetoothPairingNumericInput: bluetoothPairingAgent ? bluetoothPairingAgent.requestNumericInput : false
    readonly property bool bluetoothPairingRequiresConfirmation: bluetoothPairingAgent ? bluetoothPairingAgent.requestRequiresConfirmation : false
    readonly property string bluetoothPairingTitle: bluetoothPairingAgent ? bluetoothPairingAgent.promptTitle : ""
    readonly property string bluetoothPairingMessage: bluetoothPairingAgent ? bluetoothPairingAgent.promptMessage : ""
    readonly property string bluetoothPairingDisplayedCode: bluetoothPairingAgent ? bluetoothPairingAgent.displayedCode : ""
    readonly property bool hasConnectivityPrompt: wifiPendingPasswordSsid.length > 0 || bluetoothPairingActive
    readonly property bool anyConnectivityPanelOpen: wifiPanelOpen || bluetoothPanelOpen
    readonly property string wifiStatusText: wifiController ? wifiController.statusText : "Unavailable"
    readonly property string bluetoothStatusText: buildBluetoothStatusText()
    readonly property string bluetoothAvailabilityMessage: bluetoothAvailable ? "" : "No Bluetooth adapter is available."
    readonly property string batteryModeStatusText: buildBatteryModeStatusText()

    function clamp01(value) {
        return Math.max(0, Math.min(1, value));
    }
    function trimString(value) {
        if (value === undefined || value === null)
            return "";
        return String(value).trim();
    }

    function batteryModeLabel(index) {
        if (index <= 0)
            return "Power Saver";
        if (index >= 2)
            return "Performance";
        return "Balanced";
    }
    function batteryModeCommand(index) {
        if (index <= 0)
            return "power-saver";
        if (index >= 2)
            return "performance";
        return "balanced";
    }
    function batteryModeIndexForCommand(command) {
        const normalized = trimString(command).toLowerCase();
        if (normalized === "power-saver" || normalized === "bat")
            return 0;
        if (normalized === "performance" || normalized === "ac")
            return 2;
        return 1;
    }
    function setBatteryModeVisualIndex(index, animate) {
        batteryModeIndex = Math.max(0, Math.min(2, index));
    }
    function setBatteryDrawerOpen(open) {
        batteryDrawerOpen = !!open;
        batteryDrawerSettling = true;
        batteryDrawerProgress = batteryDrawerOpen ? 1 : 0;
        batteryDrawerSettleTimer.restart();
        if (batteryDrawerOpen && !batteryTlpChecked)
            refreshBatteryModeState();
    }
    readonly property string batteryTileSubtitle: {
        if (batteryModeError.length > 0)
            return batteryModeError;
        return batteryModeStatusText;
    }
    function cycleBatteryMode() {
        selectBatteryMode((batteryModeAppliedIndex + 1) % 3);
    }
    function toggleBatteryDrawer() {
        setBatteryDrawerOpen(!batteryDrawerOpen);
    }
    function refreshBatteryModeState() {
        if (batteryModeStateRunning)
            return;
        batteryModeStateRunning = true;
        SystemServices.requestTlpState();
    }
    function applyBatteryModeState(available, profile, output, errorString) {
        batteryModeStateRunning = false;
        batteryTlpChecked = true;
        batteryTlpAvailable = !!available;
        if (!batteryTlpAvailable) {
            batteryModeBusy = false;
            batteryModeError = trimString(errorString).length > 0 ? errorString : "TLP is not installed.";
            setBatteryModeVisualIndex(batteryModeAppliedIndex, true);
            return;
        }
        if (batteryModeError === "TLP is not installed.")
            batteryModeError = "";
        let resolvedProfile = trimString(profile);
        if (resolvedProfile.length === 0) {
            const profileMatch = String(output || "").match(/TLP profile\s*=\s*([a-z-]+)/i);
            if (profileMatch)
                resolvedProfile = profileMatch[1];
        }
        if (resolvedProfile.length > 0) {
            const nextIndex = batteryModeIndexForCommand(resolvedProfile);
            batteryModeAppliedIndex = nextIndex;
            setBatteryModeVisualIndex(nextIndex, true);
            if (batteryModeRefreshPollsRemaining > 0 && nextIndex === batteryModePendingIndex) {
                batteryModeRefreshPollsRemaining = 0;
                batteryModeRefreshTimer.stop();
                batteryModeError = "";
                batteryModeInfoMessage = batteryModeLabel(nextIndex) + " active.";
            }
        }
    }
    function buildBatteryModeStatusText() {
        if (batteryModeBusy)
            return "Applying " + batteryModeLabel(batteryModePendingIndex);
        if (trimString(userConfig.tlpPermissionMode) === "skip")
            return "TLP disabled";
        if (!batteryTlpChecked)
            return "Checking TLP";
        if (!batteryTlpAvailable)
            return "TLP is not installed";
        return batteryModeLabel(batteryModeIndex);
    }
    function rollbackBatteryMode(message) {
        batteryModeBusy = false;
        batteryModeError = message;
        batteryModeInfoMessage = "";
        batteryModeDragOffset = 0;
        setBatteryModeVisualIndex(batteryModeAppliedIndex, true);
    }
    function classifyBatteryModeFailure(exitCode) {
        const details = trimString(batteryModeLastCommandOutput).toLowerCase();
        if (details.indexOf("sorry, try again") >= 0 || details.indexOf("incorrect password attempt") >= 0)
            return "The configured sudo password did not work.";
        if (details.indexOf("pkexec") >= 0 && details.indexOf("not installed") >= 0)
            return "Install pkexec or set tlpSudoPassword in userconfig.json.";
        if (details.indexOf("sudo is not installed") >= 0)
            return "sudo is not installed.";
        if (details.indexOf("sudo:") >= 0 && details.indexOf("password") >= 0) {
            if (trimString(userConfig.tlpPermissionMode) === "ask")
                return "Install pkexec or set tlpSudoPassword in userconfig.json.";
            return "sudo needs a password; set tlpSudoPassword in userconfig.json.";
        }
        if (details.indexOf("sudo:") >= 0 && details.indexOf("no new privileges") >= 0)
            return "sudo is blocked by the current process security flags.";
        if (details.indexOf("sudo:") >= 0 && details.indexOf("a terminal is required") >= 0)
            return "sudo needs a real terminal, but the panel could not open one.";
        if (details.indexOf("missing root privilege") >= 0)
            return "TLP needs admin permission.";
        if (details.indexOf("command not found") >= 0 || details.indexOf("not found") >= 0) {
            if (details.indexOf("tlp") >= 0)
                return "TLP is not installed.";
        }
        if (exitCode === 127)
            return "TLP is not installed.";
        if (exitCode === 126)
            return "Install pkexec or set tlpSudoPassword in userconfig.json.";
        return "TLP could not apply that mode.";
    }
    function queueBatteryModeStateRefresh(polls) {
        batteryModeRefreshPollsRemaining = Math.max(0, polls);
        if (batteryModeRefreshPollsRemaining > 0)
            batteryModeRefreshTimer.restart();
        else
            batteryModeRefreshTimer.stop();
    }
    function selectBatteryMode(index) {
        if (batteryModeBusy) {
            if (batteryModeSetterRunning)
                SystemServices.cancelTlpApply();
            batteryModeBusy = false;
            batteryModeSetterRunning = false;
        }
        queueBatteryModeStateRefresh(0);
        const nextIndex = Math.max(0, Math.min(2, index));
        if (trimString(userConfig.tlpPermissionMode) === "skip") {
            rollbackBatteryMode("TLP mode switching is disabled in userconfig.json.");
            return;
        }
        if (!batteryTlpChecked) {
            refreshBatteryModeState();
            rollbackBatteryMode("Checking TLP. Try again in a moment.");
            return;
        }
        if (!batteryTlpAvailable) {
            rollbackBatteryMode("TLP is not installed.");
            return;
        }
        if (nextIndex === batteryModeAppliedIndex) {
            batteryModeError = "";
            batteryModeInfoMessage = batteryModeLabel(nextIndex) + " active.";
            setBatteryModeVisualIndex(nextIndex, true);
            return;
        }
        batteryModePendingIndex = nextIndex;
        batteryModeBusy = true;
        batteryModeSetterRunning = true;
        batteryModeError = "";
        batteryModeInfoMessage = "Applying " + batteryModeLabel(nextIndex) + "...";
        setBatteryModeVisualIndex(nextIndex, true);
        batteryModeLastCommandOutput = "";
        SystemServices.setTlpMode(batteryModeCommand(nextIndex), trimString(userConfig.tlpSudoPassword));
    }
    function finishBatteryModeApply(success, exitCode, output, errorString) {
        batteryModeSetterRunning = false;
        batteryModeBusy = false;
        batteryModeLastCommandOutput = trimString(output);
        if (batteryModeLastCommandOutput.length === 0)
            batteryModeLastCommandOutput = trimString(errorString);
        if (!success) {
            rollbackBatteryMode(classifyBatteryModeFailure(exitCode));
            return;
        }
        batteryModeAppliedIndex = batteryModePendingIndex;
        batteryModeError = "";
        batteryModeInfoMessage = batteryModeLabel(batteryModeAppliedIndex) + " active.";
        setBatteryModeVisualIndex(batteryModeAppliedIndex, true);
        refreshBatteryModeState();
    }

    // Night Light is a hyprsunset process that has to outlive this panel: the panel is destroyed
    // every time the control center closes, and a child process would be killed with it. So
    // hyprsunset is started detached, and the panel only asks whether it is running.
    function startNightLight() {
        Quickshell.execDetached(["sh", "-c", "pkill -x hyprsunset; exec hyprsunset --temperature " + nightLightTemperature]);
    }
    function stopNightLight() {
        Quickshell.execDetached(["pkill", "-x", "hyprsunset"]);
    }
    // re-read whether hyprsunset is running (and at what temperature) from the system
    function refreshNightLightState() {
        if (nightLightBusy || nightLightCheckProcess.running)
            return;
        nightLightCheckProcess.running = true;
    }

    function toggleNightLight() {
        if (nightLightBusy)
            return;
        if (nightLightEnabled) {
            nightLightEnabled = false;
            stopNightLight();
            requestNotification("Night Light", "Night Light disabled", "");
        } else {
            nightLightBusy = true;
            startNightLight();
            // give it a moment to start, then confirm it is really running
            nightLightVerifyTimer.restart();
        }
    }

    // Called by the Display page while the temperature slider moves (apply=false) and on release (apply=true).
    function setNightLightTemperature(kelvin, apply) {
        nightLightTemperature = Math.max(1000, Math.min(10000, Math.round(kelvin)));
        if (!nightLightEnabled)
            return;
        if (apply) {
            nightLightApplyTimer.stop();
            startNightLight();
        } else {
            nightLightApplyTimer.restart();
        }
    }

    function openSubPage(page) {
        closeConnectivityPanels();
        subPage = page;
    }
    function closeSubPage() {
        if (subPage === "")
            return;
        subPage = "";
        // pages talk to PipeWire / brightnessctl directly, so re-read what the main sliders show
        SystemServices.requestVolume();
        SystemServices.requestBrightness();
    }

    // Focus = do-not-disturb on the shell's own notification server (Notifs).
    // focusEnabled is bound from outside; the owner applies the change.
    function toggleFocus() {
        focusToggleRequested(!focusEnabled);
    }

    // ---- layout (driven by the Control Center page in settings) ----
    // Every control sits on a grid of gridCols columns; CcLayout turns a cell into a rectangle.
    readonly property real headerHeight: 28
    readonly property real layoutPadding: 24
    readonly property int gridCols: CcLayout.clampCols(layoutCols)
    // repaired copy of the saved layout: unknown ids dropped, sizes clamped, overlaps resolved
    readonly property var gridItems: CcLayout.sanitize(layoutItems, gridCols)
    // never leave the panel completely empty
    readonly property bool headerShown: layoutShowHeader || gridItems.length === 0
    readonly property real gridWidth: mainView.width
    readonly property real gridTop: headerShown ? headerHeight + CcLayout.GAP : 0
    readonly property real contentHeight: gridItems.length === 0 ? headerHeight : gridTop + CcLayout.gridHeight(gridItems)

    // pixel rectangle {x, y, w, h} of a control inside mainView, or null when it was removed
    function ctrl(id) {
        const item = CcLayout.byId(gridItems, id);
        if (!item)
            return null;
        const r = CcLayout.rect(item, gridCols, gridWidth);
        return {
            x: r.x,
            y: gridTop + r.y,
            w: r.w,
            h: r.h
        };
    }
    function ctrlShown(id) {
        return CcLayout.byId(gridItems, id) !== null;
    }
    function ctrlX(id) {
        const r = ctrl(id);
        return r ? r.x : 0;
    }
    function ctrlY(id) {
        const r = ctrl(id);
        return r ? r.y : 0;
    }
    function ctrlW(id) {
        const r = ctrl(id);
        return r ? r.w : 0;
    }
    function ctrlH(id) {
        const r = ctrl(id);
        return r ? r.h : 0;
    }
    readonly property real layoutHeight: layoutPadding + (subPageOpen ? subPageContentHeight : contentHeight)
    readonly property real layoutMaxHeight: layoutPadding + Math.max(contentHeight, subPageContentHeight)

    function clearWifiPrompt() {
        wifiPendingPasswordSsid = "";
        wifiPendingPasswordValue = "";
        wifiLocalInfoMessage = "";
        wifiLocalError = "";
    }
    function clearWifiMessages() {
        wifiLocalInfoMessage = "";
        wifiLocalError = "";
        if (wifiController)
            wifiController.clearMessages();
    }
    function clearBluetoothMessages() {
        bluetoothInfoMessage = "";
        bluetoothError = "";
    }
    function submitBluetoothPairingSecret() {
        if (!bluetoothPairingAgent || !bluetoothPairingRequiresInput)
            return;
        const secret = trimString(bluetoothPendingSecretValue);
        if (!secret) {
            bluetoothError = bluetoothPairingNumericInput ? "Enter the 6-digit passkey first." : "Enter the PIN first.";
            return;
        }
        if (bluetoothPairingNumericInput && !/^\d{1,6}$/.test(secret)) {
            bluetoothError = "Passkeys must be 1 to 6 digits.";
            return;
        }
        bluetoothError = "";
        bluetoothPairingAgent.submitSecret(secret);
        bluetoothPendingSecretValue = "";
    }
    function confirmBluetoothPairing() {
        if (!bluetoothPairingAgent)
            return;
        bluetoothError = "";
        bluetoothPairingAgent.confirmRequest();
    }
    function cancelBluetoothPairing() {
        if (!bluetoothPairingAgent)
            return;
        bluetoothPairingAgent.cancelRequest();
        bluetoothPendingSecretValue = "";
    }
    function isConnectivityPanelOpen(kind) {
        if (kind === "wifi")
            return wifiPanelOpen;
        if (kind === "bluetooth")
            return bluetoothPanelOpen;
        return false;
    }
    function setConnectivityPanelOpen(kind, open, emitSignal) {
        const nextOpen = !!open;
        if (kind === "wifi") {
            wifiPanelOpen = nextOpen;
            if (nextOpen) {
                bluetoothPanelOpen = false;
                if (showCondition) {
                    requestWifiStateRefresh();
                    if (wifiSupported && wifiEnabled)
                        requestWifiListRefresh(true);
                }
            } else {
                clearWifiPrompt();
                clearWifiMessages();
            }
        } else if (kind === "bluetooth") {
            bluetoothPanelOpen = nextOpen;
            if (nextOpen) {
                wifiPanelOpen = false;
            } else {
                if (bluetoothPairingActive)
                    cancelBluetoothPairing();
                if (bluetoothAdapter && bluetoothAdapter.discovering)
                    bluetoothAdapter.discovering = false;
                bluetoothScanStopTimer.stop();
                bluetoothPairAndConnectPath = "";
                bluetoothPendingSecretValue = "";
                clearBluetoothMessages();
            }
        }
    }
    function toggleConnectivityOverlay(kind) {
        setConnectivityPanelOpen(kind, !isConnectivityPanelOpen(kind));
    }
    function closeConnectivityPanels(emitSignals) {
        setConnectivityPanelOpen("wifi", false);
        setConnectivityPanelOpen("bluetooth", false);
        clearWifiPrompt();
        clearWifiMessages();
        clearBluetoothMessages();
    }
    function requestWifiStateRefresh() {
        if (!showCondition || !wifiController)
            return;
        wifiController.refreshState();
    }
    function requestWifiListRefresh(rescan) {
        if (!showCondition || !wifiController)
            return;
        if (!wifiSupported || !wifiAvailable || !wifiEnabled)
            return;
        wifiController.refreshNetworks(!!rescan);
    }
    function toggleWifiEnabled() {
        clearWifiPrompt();
        clearWifiMessages();
        if (wifiController)
            wifiController.setEnabled(!wifiEnabled);
    }
    function disconnectWifi() {
        if (!wifiSupported || !wifiAvailable) {
            wifiLocalError = wifiAvailabilityMessage.length > 0 ? wifiAvailabilityMessage : "No Wi-Fi device is available.";
            return;
        }
        clearWifiPrompt();
        clearWifiMessages();
        if (wifiController)
            wifiController.disconnectCurrent();
    }
    function connectWifiNetwork(network) {
        if (!network)
            return;
        if (!wifiSupported) {
            wifiLocalError = wifiAvailabilityMessage.length > 0 ? wifiAvailabilityMessage : "Wi-Fi control is unavailable.";
            return;
        }
        if (!wifiAvailable) {
            wifiLocalError = wifiAvailabilityMessage.length > 0 ? wifiAvailabilityMessage : "No Wi-Fi device is available.";
            return;
        }
        if (!wifiEnabled) {
            wifiLocalError = "Turn on Wi-Fi first.";
            return;
        }
        if (network.connected)
            return;
        const ssid = trimString(network.ssid);
        const networkType = trimString(network.type);
        const secure = !!network.secure;
        const savedConnection = !!network.savedConnection;
        if (!ssid) {
            wifiLocalError = "Hidden networks are not supported in this panel yet.";
            return;
        }
        if (!savedConnection && networkType === "wep") {
            wifiLocalError = "WEP networks aren't supported by this panel.";
            return;
        }
        if (!savedConnection && networkType === "8021x") {
            wifiLocalError = "802.1X networks need to be provisioned first.";
            return;
        }
        clearWifiPrompt();
        clearWifiMessages();
        if (savedConnection) {
            if (wifiController)
                wifiController.connectToNetwork(ssid);
            return;
        }
        if (!secure) {
            if (wifiController)
                wifiController.connectToNetwork(ssid);
            return;
        }
        wifiPendingPasswordSsid = ssid;
        wifiPendingPasswordValue = "";
        wifiLocalInfoMessage = "Enter the password for " + ssid + ".";
    }
    function submitWifiPassword() {
        const ssid = trimString(wifiPendingPasswordSsid);
        if (!ssid)
            return;
        if (trimString(wifiPendingPasswordValue).length === 0) {
            wifiLocalError = "Enter a password first.";
            return;
        }
        const password = wifiPendingPasswordValue;
        clearWifiPrompt();
        clearWifiMessages();
        if (wifiController)
            wifiController.connectToNetwork(ssid, password);
    }
    function applyBrightnessSnapshot(value) {
        if (value >= 0)
            syncBrightnessFromLevel(value);
    }
    function applyVolumeSnapshot(value) {
        if (value >= 0)
            syncVolumeFromLevel(value);
    }
    function flushBrightness(force) {
        const nextValue = clamp01(pendingBrightness);
        if (!force && Math.abs(nextValue - lastAppliedBrightness) < 0.01)
            return;
        if (brightnessSetterRunning) {
            brightnessApplyTimer.restart();
            return;
        }
        lastAppliedBrightness = nextValue;
        brightnessSetterRunning = true;
        SystemServices.setBrightness(nextValue);
    }
    function queueBrightness(value) {
        localBrightness = clamp01(value);
        if (showCondition && !sliderIntroPending)
            displayedBrightness = localBrightness;
        pendingBrightness = localBrightness;
        brightnessApplyTimer.restart();
    }
    function flushVolume(force) {
        const nextValue = clamp01(pendingVolume);
        if (!force && Math.abs(nextValue - lastAppliedVolume) < 0.01)
            return;
        if (volumeSetterRunning) {
            volumeApplyTimer.restart();
            return;
        }
        lastAppliedVolume = nextValue;
        volumeSetterRunning = true;
        SystemServices.setVolume(nextValue);
    }
    function queueVolume(value) {
        localVolume = clamp01(value);
        if (showCondition && !sliderIntroPending)
            displayedVolume = localVolume;
        pendingVolume = localVolume;
        volumeApplyTimer.restart();
    }
    function syncBrightnessFromLevel(level) {
        if (level < 0)
            return;
        localBrightness = clamp01(level);
        if (showCondition && !sliderIntroPending)
            displayedBrightness = localBrightness;
        pendingBrightness = localBrightness;
        lastAppliedBrightness = localBrightness;
    }
    function syncVolumeFromLevel(level) {
        if (level < 0)
            return;
        localVolume = clamp01(level);
        if (showCondition && !sliderIntroPending)
            displayedVolume = localVolume;
        pendingVolume = localVolume;
        lastAppliedVolume = localVolume;
    }
    function syncLevelsFromProps() {
        syncBrightnessFromLevel(brightnessLevel);
        syncVolumeFromLevel(volumeLevel);
    }

    function bluetoothDeviceName(device) {
        if (!device)
            return "Unknown device";
        const preferred = trimString(device.deviceName);
        if (preferred.length > 0)
            return preferred;
        const alias = trimString(device.name);
        if (alias.length > 0)
            return alias;
        const address = trimString(device.address);
        return address.length > 0 ? address : "Unknown device";
    }
    function bluetoothDeviceStateText(device) {
        if (!device)
            return "";
        if (device.pairing)
            return "Pairing";
        switch (device.state) {
        case BluetoothDeviceState.Connecting:
            return "Connecting";
        case BluetoothDeviceState.Connected:
            return "Connected";
        case BluetoothDeviceState.Disconnecting:
            return "Disconnecting";
        default:
            break;
        }
        if (device.paired || device.bonded)
            return "Paired";
        return "Available";
    }
    function bluetoothDeviceSubtitle(device) {
        const parts = [];
        const stateLabel = bluetoothDeviceStateText(device);
        if (stateLabel.length > 0)
            parts.push(stateLabel);
        if (device && device.batteryAvailable)
            parts.push(bluetoothBatteryPercent(device) + "%");
        return parts.join(" • ");
    }
    function bluetoothBatteryPercent(device) {
        if (!device || !device.batteryAvailable)
            return -1;
        const rawValue = Math.max(0, Number(device.battery) || 0);
        return Math.max(0, Math.min(100, Math.round(rawValue <= 1 ? rawValue * 100 : rawValue)));
    }
    function bluetoothDeviceMatchesSection(device, section) {
        if (!device)
            return false;
        const paired = device.paired || device.bonded;
        if (section === "connected")
            return device.connected;
        if (section === "paired")
            return !device.connected && paired;
        if (section === "available")
            return !paired;
        return false;
    }
    function buildBluetoothStatusText() {
        if (!bluetoothAvailable)
            return "Unavailable";
        if (!bluetoothEnabled)
            return "Off";
        const devices = bluetoothDeviceValues || [];
        const connectedNames = [];
        for (let index = 0; index < devices.length; index++) {
            const device = devices[index];
            if (device && device.connected)
                connectedNames.push(bluetoothDeviceName(device));
        }
        if (connectedNames.length === 1)
            return connectedNames[0];
        if (connectedNames.length > 1)
            return connectedNames[0] + " +" + (connectedNames.length - 1);
        if (bluetoothAdapter.discovering)
            return "Scanning";
        return bluetoothBusy ? "Working..." : "On";
    }
    function toggleBluetoothEnabled() {
        if (!bluetoothAdapter) {
            bluetoothError = "No Bluetooth adapter is available.";
            return;
        }
        bluetoothError = "";
        bluetoothInfoMessage = "";
        bluetoothPairAndConnectPath = "";
        if (bluetoothAdapter.discovering)
            bluetoothAdapter.discovering = false;
        bluetoothAdapter.enabled = !bluetoothAdapter.enabled;
    }
    function toggleBluetoothScan() {
        if (!bluetoothAdapter) {
            bluetoothError = "No Bluetooth adapter is available.";
            return;
        }
        if (!bluetoothEnabled) {
            bluetoothError = "Turn on Bluetooth first.";
            return;
        }
        bluetoothError = "";
        if (bluetoothAdapter.discovering) {
            bluetoothAdapter.discovering = false;
            bluetoothInfoMessage = "";
            bluetoothScanStopTimer.stop();
        } else {
            bluetoothAdapter.discovering = true;
            bluetoothInfoMessage = "Scanning for nearby devices...";
            bluetoothScanStopTimer.restart();
        }
    }
    function handleBluetoothDevicePressed(device) {
        if (!device)
            return;
        if (!bluetoothAdapter || !bluetoothEnabled) {
            bluetoothError = "Turn on Bluetooth first.";
            return;
        }
        bluetoothError = "";
        if (device.connected) {
            bluetoothInfoMessage = "";
            device.disconnect();
            return;
        }
        if (device.paired || device.bonded) {
            bluetoothInfoMessage = "";
            device.connect();
            return;
        }
        bluetoothPairAndConnectPath = device.dbusPath;
        bluetoothInfoMessage = "Pairing " + bluetoothDeviceName(device) + "...";
        device.pair();
    }
    function forgetBluetoothDevice(device) {
        if (!device)
            return;
        if (bluetoothPairAndConnectPath === device.dbusPath)
            bluetoothPairAndConnectPath = "";
        device.forget();
    }

    anchors.fill: parent
    anchors.margins: 12
    opacity: showCondition ? 1 : 0
    visible: opacity > 0

    onBrightnessLevelChanged: syncBrightnessFromLevel(brightnessLevel)
    onVolumeLevelChanged: syncVolumeFromLevel(volumeLevel)
    onShowConditionChanged: {
        if (showCondition) {
            syncLevelsFromProps();
            sliderIntroPending = true;
            displayedBrightness = localBrightness;
            displayedVolume = localVolume;
            sliderIntroTimer.interval = sliderIntroDelay;
            sliderIntroTimer.restart();
            refreshBatteryModeState();
            refreshNightLightState();
            requestWifiStateRefresh();
            if (wifiPanelOpen && wifiSupported && wifiEnabled)
                requestWifiListRefresh(true);
        } else {
            sliderIntroTimer.stop();
            sliderIntroPending = false;
            displayedBrightness = localBrightness;
            displayedVolume = localVolume;
            closeConnectivityPanels();
            subPage = "";
        }
    }

    Component.onCompleted: {
        syncLevelsFromProps();
        displayedBrightness = localBrightness;
        displayedVolume = localVolume;
        SystemServices.requestBrightness();
        SystemServices.requestVolume();
        refreshBatteryModeState();
        refreshNightLightState();
    }

    Behavior on opacity {
        NumberAnimation {
            duration: showCondition ? 240 : 100
            easing.type: Easing.InOutQuad
        }
    }
    Behavior on displayedBrightness {
        enabled: controlCenter.showCondition && !controlCenter.sliderIntroPending && !brightnessCard.pressed
        NumberAnimation {
            duration: 130
            easing.type: Easing.OutCubic
        }
    }
    Behavior on displayedVolume {
        enabled: controlCenter.showCondition && !controlCenter.sliderIntroPending && !volumeCard.pressed
        NumberAnimation {
            duration: 130
            easing.type: Easing.OutCubic
        }
    }
    Behavior on batteryDrawerProgress {
        enabled: !controlCenter.batteryDrawerDragging
        NumberAnimation {
            id: batteryDrawerProgressAnimation
            duration: 240
            easing.type: Easing.OutCubic
        }
    }
    // asks the system whether hyprsunset is running: prints "<pid> hyprsunset --temperature <K>"
    Process {
        id: nightLightCheckProcess
        command: ["pgrep", "-a", "-x", "hyprsunset"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                // ignore blank lines and processes that have already exited
                const live = text.split("\n").filter(l => l.trim() !== "" && l.indexOf("<defunct>") === -1);
                const line = live.length > 0 ? live[0].trim() : "";
                const found = line !== "";
                if (controlCenter.nightLightBusy) {
                    // we just tried to start it
                    controlCenter.nightLightBusy = false;
                    controlCenter.nightLightEnabled = found;
                    if (found)
                        controlCenter.requestNotification("Night Light", "Night Light enabled", controlCenter.nightLightTemperature + "K");
                    else
                        controlCenter.requestNotification("Night Light", "Night Light could not start", "Is hyprsunset installed?");
                    return;
                }
                controlCenter.nightLightEnabled = found;
                const match = line.match(/--temperature[ =](\d+)/) || line.match(/\s-t[ =]?(\d+)/);
                if (found && match)
                    controlCenter.nightLightTemperature = Math.max(1000, Math.min(10000, parseInt(match[1])));
            }
        }
    }
    Qml.Timer {
        id: nightLightVerifyTimer
        interval: 600
        repeat: false
        onTriggered: nightLightCheckProcess.running = true
    }
    Qml.Timer {
        id: nightLightApplyTimer
        interval: 140
        repeat: false
        onTriggered: {
            if (controlCenter.nightLightEnabled)
                controlCenter.startNightLight();
        }
    }
    Connections {
        target: SystemServices
        function onTlpStateReady(available, profile, output, errorString) {
            controlCenter.applyBatteryModeState(available, profile, output, errorString);
        }
        function onTlpSetFinished(success, exitCode, output, errorString) {
            controlCenter.finishBatteryModeApply(success, exitCode, output, errorString);
        }
        function onBrightnessSnapshotReady(value, errorString) {
            if (errorString === "")
                controlCenter.applyBrightnessSnapshot(value);
        }
        function onBrightnessSetFinished(value, success, errorString) {
            controlCenter.brightnessSetterRunning = false;
            if (success)
                controlCenter.applyBrightnessSnapshot(value);
            if (success && Math.abs(controlCenter.pendingBrightness - controlCenter.lastAppliedBrightness) >= 0.01)
                brightnessApplyTimer.restart();
        }
        function onVolumeSnapshotReady(value, muted, errorString) {
            if (errorString === "")
                controlCenter.applyVolumeSnapshot(value);
        }
        function onVolumeSetFinished(value, success, errorString) {
            controlCenter.volumeSetterRunning = false;
            if (success)
                controlCenter.applyVolumeSnapshot(value);
            if (success && Math.abs(controlCenter.pendingVolume - controlCenter.lastAppliedVolume) >= 0.01)
                volumeApplyTimer.restart();
        }
    }

    Qml.Timer {
        id: brightnessApplyTimer
        interval: 55
        repeat: false
        onTriggered: controlCenter.flushBrightness(false)
    }
    Qml.Timer {
        id: volumeApplyTimer
        interval: 55
        repeat: false
        onTriggered: controlCenter.flushVolume(false)
    }
    Qml.Timer {
        id: sliderIntroTimer
        interval: controlCenter.sliderIntroDelay
        repeat: false
        onTriggered: {
            controlCenter.sliderIntroPending = false;
            controlCenter.displayedBrightness = controlCenter.localBrightness;
            controlCenter.displayedVolume = controlCenter.localVolume;
        }
    }
    Qml.Timer {
        id: batteryModeRefreshTimer
        interval: 1500
        repeat: true
        onTriggered: {
            if (controlCenter.batteryModeRefreshPollsRemaining <= 0) {
                stop();
                return;
            }
            controlCenter.batteryModeRefreshPollsRemaining -= 1;
            controlCenter.refreshBatteryModeState();
            if (controlCenter.batteryModeRefreshPollsRemaining <= 0)
                stop();
        }
    }
    Qml.Timer {
        id: bluetoothScanStopTimer
        interval: 8000
        repeat: false
        onTriggered: {
            if (controlCenter.bluetoothAdapter && controlCenter.bluetoothAdapter.discovering)
                controlCenter.bluetoothAdapter.discovering = false;
            controlCenter.bluetoothInfoMessage = "";
        }
    }
    Qml.Timer {
        id: batteryDrawerSettleTimer
        interval: 300
        repeat: false
        onTriggered: controlCenter.batteryDrawerSettling = false
    }

    Connections {
        target: wifiController
        function onEnabledChanged() {
            if (!controlCenter.wifiEnabled)
                controlCenter.clearWifiPrompt();
        }
    }
    Connections {
        target: bluetoothAdapter
        function onEnabledChanged() {
            if (!controlCenter.bluetoothAdapter.enabled) {
                controlCenter.bluetoothPairAndConnectPath = "";
                controlCenter.bluetoothInfoMessage = "";
                controlCenter.bluetoothError = "";
                controlCenter.bluetoothScanStopTimer.stop();
            }
        }
        function onDiscoveringChanged() {
            if (!controlCenter.bluetoothAdapter.discovering)
                controlCenter.bluetoothScanStopTimer.stop();
        }
    }
    Connections {
        target: bluetoothPairingAgent
        function onRequestChanged() {
            controlCenter.bluetoothPendingSecretValue = "";
            if (controlCenter.bluetoothPairingActive) {
                controlCenter.bluetoothError = "";
                controlCenter.setConnectivityPanelOpen("bluetooth", true);
            }
        }
        function onRegistrationErrorChanged() {
            if (!controlCenter.bluetoothPairingAgent)
                return;
            if (!controlCenter.bluetoothPairingAgent.registered && controlCenter.bluetoothPairingAgent.registrationError.length > 0 && controlCenter.bluetoothPanelOpen)
                controlCenter.bluetoothError = controlCenter.bluetoothPairingAgent.registrationError;
        }
    }

    Item {
        anchors.fill: parent

        Item {
            id: mainView
            anchors.fill: parent
            visible: !controlCenter.anyConnectivityPanelOpen && !controlCenter.subPageOpen
            opacity: (controlCenter.anyConnectivityPanelOpen || controlCenter.subPageOpen) ? 0 : 1
            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.InOutQuad
                }
            }

            // Click on empty space (e.g. between the clock and the battery) closes the control center.
            MouseArea {
                anchors.fill: parent
                z: -1
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: controlCenter.closeRequested()
            }

            Item {
                visible: controlCenter.headerShown
                y: 0
                width: parent.width
                height: 28

                Item {
                    anchors.left: parent.left
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 220
                    height: parent.height

                    Text {
                        id: timeLabel
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: currentTime
                        color: TideTheme.fg
                        font.pixelSize: 19
                        font.family: heroFontFamily
                        font.weight: Font.Bold
                        font.letterSpacing: -0.45
                    }
                    Text {
                        id: dateLabel
                        anchors.left: timeLabel.right
                        anchors.leftMargin: 10
                        anchors.baseline: timeLabel.baseline
                        text: currentDateLabel
                        color: dateMouse.containsMouse ? TideTheme.fg : textSecondary
                        font.pixelSize: 12
                        font.family: textFontFamily
                        font.weight: Font.Medium

                        Behavior on color {
                            ColorAnimation {
                                duration: 100
                            }
                        }

                        MouseArea {
                            id: dateMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: controlCenter.calendarRequested()
                        }
                    }

                    Rectangle {
                        id: weatherChip
                        anchors.left: dateLabel.right
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        height: 22
                        width: weatherChipRow.implicitWidth + 14
                        radius: 11
                        color: weatherHover.containsMouse ? TideTheme.cardHover : TideTheme.card
                        visible: !!controlCenter.weatherService && controlCenter.weatherService.weatherEnabled
                        opacity: controlCenter.weatherService && controlCenter.weatherService.hasData ? 1 : 0.55

                        Row {
                            id: weatherChipRow
                            anchors.centerIn: parent
                            spacing: 4

                            WeatherIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                weatherType: controlCenter.weatherService ? controlCenter.weatherService.weatherType : "sunny"
                                iconColor: controlCenter.weatherService ? controlCenter.weatherService.iconColor : TideTheme.yellow
                                glyph: controlCenter.weatherService ? controlCenter.weatherService.iconGlyph : "\ue30d"
                                iconFontFamily: controlCenter.iconFontFamily
                                iconSize: 14
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: controlCenter.weatherService ? controlCenter.weatherService.tempString : ""
                                color: TideTheme.fg
                                font.pixelSize: 11
                                font.family: controlCenter.textFontFamily
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            id: weatherHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: controlCenter.weatherRequested()
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: batteryCapacity + " %"
                        color: TideTheme.fg
                        font.pixelSize: 15
                        font.family: textFontFamily
                        font.weight: Font.Medium
                    }

                    Item {
                        id: headerBattery
                        readonly property int bw: 34
                        readonly property int bh: 16
                        readonly property int r: 5
                        readonly property real level: Math.max(0, Math.min(100, batteryCapacity))
                        readonly property color chargingGreen: "#5fc466"
                        readonly property color fillColor: isCharging ? chargingGreen : (batteryCapacity <= 20 ? TideTheme.red : TideTheme.fg)
                        readonly property color emptyColor: TideTheme.fgA(0.35)

                        width: bw + 3
                        height: bh
                        anchors.verticalCenter: parent.verticalCenter

                        ClippingRectangle {
                            id: headerBatteryBody
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: headerBattery.bw
                            height: headerBattery.bh
                            radius: headerBattery.r
                            color: headerBattery.emptyColor
                            antialiasing: true

                            Rectangle {
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                width: parent.width * (headerBattery.level / 100.0)
                                radius: 0
                                color: headerBattery.fillColor

                                Behavior on width {
                                    NumberAnimation {
                                        duration: 300
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                Behavior on color {
                                    ColorAnimation {
                                        duration: 300
                                    }
                                }
                            }

                            Item {
                                id: bolt
                                visible: isCharging
                                anchors.centerIn: parent
                                width: 14
                                height: 14

                                readonly property real outline: 1.6
                                readonly property var offsets: [[-1, 0], [1, 0], [0, -1], [0, 1], [-0.7, -0.7], [0.7, -0.7], [-0.7, 0.7], [0.7, 0.7]]

                                Repeater {
                                    model: bolt.offsets

                                    delegate: Text {
                                        required property var modelData
                                        anchors.centerIn: parent
                                        anchors.horizontalCenterOffset: modelData[0] * bolt.outline
                                        anchors.verticalCenterOffset: modelData[1] * bolt.outline
                                        text: "\uf0e7"
                                        color: "#1c1c1e"
                                        font.pixelSize: 13
                                        font.family: iconFontFamily
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "\uf0e7"
                                    color: "white"
                                    font.pixelSize: 13
                                    font.family: iconFontFamily
                                }
                            }
                        }

                        Rectangle {
                            width: 2
                            height: 5
                            radius: 1
                            anchors.left: headerBatteryBody.right
                            anchors.leftMargin: 1
                            anchors.verticalCenter: parent.verticalCenter
                            color: headerBattery.level >= 100 ? headerBattery.fillColor : headerBattery.emptyColor
                            Behavior on color {
                                ColorAnimation {
                                    duration: 300
                                }
                            }
                        }
                    }
                }
            }

            ControlTile {
                visible: controlCenter.ctrlShown("wifi")
                x: controlCenter.ctrlX("wifi")
                y: controlCenter.ctrlY("wifi")
                width: controlCenter.ctrlW("wifi")
                height: controlCenter.ctrlH("wifi")
                title: "Wi-Fi"
                subtitle: controlCenter.wifiStatusText
                iconText: controlCenter.wifiGlyph
                iconFontFamily: controlCenter.iconFontFamily
                textFontFamily: controlCenter.textFontFamily
                active: controlCenter.wifiEnabled
                badgeToggles: controlCenter.wifiSupported && controlCenter.wifiAvailable && !controlCenter.wifiBusy
                onBadgeClicked: controlCenter.toggleWifiEnabled()
                onClicked: controlCenter.toggleConnectivityOverlay("wifi")
            }

            ControlTile {
                visible: controlCenter.ctrlShown("bluetooth")
                x: controlCenter.ctrlX("bluetooth")
                y: controlCenter.ctrlY("bluetooth")
                width: controlCenter.ctrlW("bluetooth")
                height: controlCenter.ctrlH("bluetooth")
                title: "Bluetooth"
                subtitle: controlCenter.bluetoothStatusText
                iconText: controlCenter.bluetoothGlyph
                iconFontFamily: controlCenter.iconFontFamily
                textFontFamily: controlCenter.textFontFamily
                active: controlCenter.bluetoothEnabled
                badgeToggles: controlCenter.bluetoothAvailable && !controlCenter.bluetoothBusy
                onBadgeClicked: controlCenter.toggleBluetoothEnabled()
                onClicked: controlCenter.toggleConnectivityOverlay("bluetooth")
            }

            ControlTile {
                visible: controlCenter.ctrlShown("focus")
                x: controlCenter.ctrlX("focus")
                y: controlCenter.ctrlY("focus")
                width: controlCenter.ctrlW("focus")
                height: controlCenter.ctrlH("focus")
                title: "Focus"
                subtitle: controlCenter.focusEnabled ? "Paused" : "Off"
                iconText: controlCenter.focusGlyph
                iconFontFamily: controlCenter.iconFontFamily
                textFontFamily: controlCenter.textFontFamily
                active: controlCenter.focusEnabled
                busy: controlCenter.focusBusy
                onClicked: {
                    if (!controlCenter.focusBusy)
                        controlCenter.toggleFocus();
                }
            }

            ControlTile {
                visible: controlCenter.ctrlShown("battery")
                x: controlCenter.ctrlX("battery")
                y: controlCenter.ctrlY("battery")
                width: controlCenter.ctrlW("battery")
                height: controlCenter.ctrlH("battery")
                title: "Battery"
                subtitle: controlCenter.batteryTileSubtitle
                subtitleIsError: controlCenter.batteryModeError.length > 0
                iconText: controlCenter.batteryModeGlyphs[controlCenter.batteryModeIndex]
                iconFontFamily: controlCenter.iconFontFamily
                textFontFamily: controlCenter.textFontFamily
                active: controlCenter.batteryTlpAvailable && controlCenter.batteryModeIndex !== 1
                busy: controlCenter.batteryModeBusy
                onClicked: controlCenter.cycleBatteryMode()
            }

            ControlCircleButton {
                visible: controlCenter.ctrlShown("lock")
                x: controlCenter.ctrlX("lock")
                y: controlCenter.ctrlY("lock")
                width: controlCenter.ctrlW("lock")
                height: controlCenter.ctrlH("lock")
                iconText: controlCenter.lockGlyph
                iconFontFamily: controlCenter.iconFontFamily
                onClicked: {
                    controlCenter.closeRequested();
                    Quickshell.execDetached(["qs", "ipc", "-p", "/usr/share/tide-island", "call", "tide", "lock"]);
                }
            }

            ControlCircleButton {
                visible: controlCenter.ctrlShown("nightlight")
                x: controlCenter.ctrlX("nightlight")
                y: controlCenter.ctrlY("nightlight")
                width: controlCenter.ctrlW("nightlight")
                height: controlCenter.ctrlH("nightlight")
                iconText: controlCenter.nightLightGlyph
                iconFontFamily: controlCenter.iconFontFamily
                active: controlCenter.nightLightEnabled
                busy: controlCenter.nightLightBusy
                onClicked: controlCenter.toggleNightLight()
            }

            ControlSliderCard {
                id: brightnessCard
                visible: controlCenter.ctrlShown("display")
                x: controlCenter.ctrlX("display")
                y: controlCenter.ctrlY("display")
                width: controlCenter.ctrlW("display")
                height: controlCenter.ctrlH("display")
                title: "Display"
                openable: true
                onOpened: controlCenter.openSubPage("display")
                iconText: controlCenter.brightnessIconGlyph
                iconFontFamily: controlCenter.iconFontFamily
                textFontFamily: controlCenter.textFontFamily
                value: controlCenter.displayedBrightness
                knobSize: controlCenter.sliderKnobSize
                moduleColor: controlCenter.moduleColor
                moduleHover: controlCenter.moduleHover
                trackColor: controlCenter.trackColor
                textPrimary: controlCenter.textPrimary
                textSecondary: controlCenter.textSecondary
                onInteractionStarted: {
                    if (controlCenter.sliderIntroPending) {
                        sliderIntroTimer.stop();
                        controlCenter.sliderIntroPending = false;
                        controlCenter.displayedBrightness = controlCenter.localBrightness;
                        controlCenter.displayedVolume = controlCenter.localVolume;
                    }
                }
                onValueMoved: function (value) {
                    controlCenter.queueBrightness(value);
                }
                onCommitRequested: {
                    brightnessApplyTimer.stop();
                    controlCenter.flushBrightness(true);
                }
                onCancelRequested: SystemServices.requestBrightness()
            }

            ControlSliderCard {
                id: volumeCard
                visible: controlCenter.ctrlShown("sound")
                x: controlCenter.ctrlX("sound")
                y: controlCenter.ctrlY("sound")
                width: controlCenter.ctrlW("sound")
                height: controlCenter.ctrlH("sound")
                title: "Sound"
                openable: true
                onOpened: controlCenter.openSubPage("sound")
                iconText: controlCenter.volumeIconGlyph
                iconFontFamily: controlCenter.iconFontFamily
                textFontFamily: controlCenter.textFontFamily
                value: controlCenter.displayedVolume
                knobSize: controlCenter.sliderKnobSize
                moduleColor: controlCenter.moduleColor
                moduleHover: controlCenter.moduleHover
                trackColor: controlCenter.trackColor
                textPrimary: controlCenter.textPrimary
                textSecondary: controlCenter.textSecondary
                onInteractionStarted: {
                    if (controlCenter.sliderIntroPending) {
                        sliderIntroTimer.stop();
                        controlCenter.sliderIntroPending = false;
                        controlCenter.displayedBrightness = controlCenter.localBrightness;
                        controlCenter.displayedVolume = controlCenter.localVolume;
                    }
                }
                onValueMoved: function (value) {
                    controlCenter.queueVolume(value);
                }
                onCommitRequested: {
                    volumeApplyTimer.stop();
                    controlCenter.flushVolume(true);
                }
                onCancelRequested: SystemServices.requestVolume()
            }

            NotificationHistoryCard {
                visible: controlCenter.ctrlShown("notifications")
                x: controlCenter.ctrlX("notifications")
                y: controlCenter.ctrlY("notifications")
                width: controlCenter.ctrlW("notifications")
                height: controlCenter.ctrlH("notifications")
                history: controlCenter.notificationHistory
                iconFontFamily: controlCenter.iconFontFamily
                textFontFamily: controlCenter.textFontFamily
                moduleColor: controlCenter.moduleColor
                textPrimary: controlCenter.textPrimary
                textSecondary: controlCenter.textSecondary
                onClearRequested: controlCenter.notificationClearRequested()
                onDismissRequested: notif => controlCenter.notificationDismissRequested(notif)
            }
        }

        Item {
            id: subPageView
            anchors.fill: parent
            visible: controlCenter.subPageOpen
            opacity: controlCenter.subPageOpen ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.InOutQuad
                }
            }

            Item {
                id: subPageHeader
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 36

                Rectangle {
                    id: subPageBack
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: 13
                    color: subPageBackMouse.containsMouse ? TideTheme.cardHover : TideTheme.card
                    Behavior on color {
                        ColorAnimation {
                            duration: StyleTokens.durationFast
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -1
                        text: "\u2039"
                        color: TideTheme.fg
                        font.pixelSize: 18
                        font.family: controlCenter.textFontFamily
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: subPageBackMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: controlCenter.closeSubPage()
                    }
                }
                Text {
                    anchors.left: subPageBack.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: controlCenter.subPage === "sound" ? "Sound" : "Display"
                    color: TideTheme.fg
                    font.pixelSize: 15
                    font.family: controlCenter.heroFontFamily
                    font.weight: Font.Bold
                }
            }

            Loader {
                id: displayLoader
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: subPageHeader.bottom
                anchors.topMargin: 6
                anchors.bottom: parent.bottom
                active: controlCenter.subPage === "display"
                sourceComponent: DisplayPage {
                    provider: controlCenter
                    iconFontFamily: controlCenter.iconFontFamily
                    textFontFamily: controlCenter.textFontFamily
                }
            }

            Loader {
                id: soundLoader
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: subPageHeader.bottom
                anchors.topMargin: 6
                anchors.bottom: parent.bottom
                active: controlCenter.subPage === "sound"
                sourceComponent: SoundPage {
                    iconFontFamily: controlCenter.iconFontFamily
                    textFontFamily: controlCenter.textFontFamily
                }
            }
        }

        Item {
            anchors.fill: parent
            visible: controlCenter.anyConnectivityPanelOpen
            opacity: controlCenter.anyConnectivityPanelOpen ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.InOutQuad
                }
            }

            Item {
                id: connectivityHeader
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 36

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    text: "←"
                    color: TideTheme.fg
                    font.pixelSize: 16
                    font.family: controlCenter.textFontFamily
                    font.weight: Font.DemiBold
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        onClicked: controlCenter.closeConnectivityPanels()
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: controlCenter.wifiPanelOpen ? "Wi-Fi" : "Bluetooth"
                    color: TideTheme.fg
                    font.pixelSize: 15
                    font.family: controlCenter.heroFontFamily
                    font.weight: Font.Bold
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 20
                    radius: 10
                    color: (controlCenter.wifiPanelOpen ? controlCenter.wifiEnabled : controlCenter.bluetoothEnabled) ? TideTheme.accent : TideTheme.fgA(0.18)
                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }
                    Rectangle {
                        width: 16
                        height: 16
                        radius: 8
                        y: 2
                        x: (controlCenter.wifiPanelOpen ? controlCenter.wifiEnabled : controlCenter.bluetoothEnabled) ? 16 : 2
                        color: TideTheme.fg
                        Behavior on x {
                            NumberAnimation {
                                duration: 140
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (controlCenter.wifiPanelOpen)
                                controlCenter.toggleWifiEnabled();
                            else
                                controlCenter.toggleBluetoothEnabled();
                        }
                    }
                }
            }

            ConnectivityDetailPanel {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: connectivityHeader.bottom
                anchors.bottom: parent.bottom
                provider: controlCenter
                panelKind: controlCenter.wifiPanelOpen ? "wifi" : "bluetooth"
                iconFontFamily: controlCenter.iconFontFamily
                textFontFamily: controlCenter.textFontFamily
                heroFontFamily: controlCenter.heroFontFamily
                presentationProgress: controlCenter.anyConnectivityPanelOpen ? 1 : 0
            }
        }
    }
}
