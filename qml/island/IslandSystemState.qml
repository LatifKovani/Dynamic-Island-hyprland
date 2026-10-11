import QtQuick
import QtQml as Qml
import IslandBackend

// System-state bridge for the island's live controls and notifications.
Item {
    id: root

    visible: false
    width: 0
    height: 0

    signal transientRequested(string icon, real progress, string text)

    // Only volume and brightness are exposed as configurable side-swipe items.
    property var configuredLeftSwipeItems: []
    property bool playerCardActive: false
    property bool monitorFocused: true
    // Set from UiSettings by DynamicIslandWindow
    property bool batteryAlerts: true
    property bool batteryCriticalAlert: true
    property int batteryCriticalLevel: 10
    property var _notifiedMilestones: ({})
    property bool _criticalBatteryActive: false

    signal criticalBatteryRequested(string icon, real progress, string text)

    readonly property var configuredLeftSwipeIds: buildNormalizedSwipeItemIds(configuredLeftSwipeItems)
    readonly property bool hasCustomLeftItems: customLeftItems.length > 0
    readonly property string systemServicesClientId: "island-system-state-" + Math.random().toString(36).slice(2)
    readonly property string defaultStatusIcon: "\ud83c\udfa7"
    readonly property string volumeStatusIcon: "\u{F057E}"
    readonly property string muteStatusIcon: "\u{F075F}"
    readonly property string brightnessLowStatusIcon: "\u{F00DE}"
    readonly property string brightnessMediumStatusIcon: "\u{F00DF}"
    readonly property string brightnessHighStatusIcon: "\u{F00E0}"
    readonly property string chargingStatusIcon: "\uf0e7"
    readonly property string dischargingStatusIcon: "\uf244"
    readonly property string bluetoothStatusIcon: "\u{F02CB}"

    property int batteryCapacity: SysBackend.batteryCapacity
    property bool isCharging: false
    property bool _lowBatteryNotified: false
    property real currentVolume: -1
    property bool isMuted: false
    property real currentBrightness: -1
    property var cavaLevels: [0, 0, 0, 0, 0, 0, 0, 0]
    property var customLeftItems: []

    property string _lastChargeStatus: ""
    property real _lastChargeNotificationTime: 0
    property string _pendingVolType: ""
    property real _pendingVolVal: 0.0
    property string _lastVolType: ""
    property real _lastVolVal: -1.0
    property bool _bluetoothVolumeSuppressed: false
    property real _pendingBrightnessValue: 0.0
    property string _customLeftItemsSignature: ""

    onConfiguredLeftSwipeIdsChanged: {
        syncCustomLeftItems();
        refreshMissingValues();
    }
    onPlayerCardActiveChanged: updateCavaSubscription()
    onCurrentVolumeChanged: syncCustomLeftItems()
    onIsMutedChanged: syncCustomLeftItems()
    onCurrentBrightnessChanged: syncCustomLeftItems()

    Component.onCompleted: {
        const initDirection = (SysBackend.batteryStatus === "Charging" || SysBackend.batteryStatus === "Full") ? "charging" : "discharging";
        root.isCharging = (initDirection === "charging");
        root._lastChargeStatus = initDirection;
        root._lastChargeNotificationTime = Date.now();
        syncCustomLeftItems();
        refreshMissingValues();
        updateCavaSubscription();
    }
    Component.onDestruction: {
        SystemServices.setCavaClientActive(systemServicesClientId, false);
    }

    function statusIcon(name) {
        switch (name) {
        case "default":
            return defaultStatusIcon;
        case "volume":
            return volumeStatusIcon;
        case "mute":
            return muteStatusIcon;
        case "brightnessLow":
            return brightnessLowStatusIcon;
        case "brightnessMedium":
            return brightnessMediumStatusIcon;
        case "brightnessHigh":
            return brightnessHighStatusIcon;
        case "charging":
            return chargingStatusIcon;
        case "discharging":
            return dischargingStatusIcon;
        case "bluetooth":
            return bluetoothStatusIcon;
        default:
            return "";
        }
    }

    function normalizeSwipeItemId(rawId) {
        return String(rawId === undefined || rawId === null ? "" : rawId).trim().toLowerCase();
    }

    function listValues(rawItems) {
        if (!rawItems)
            return [];
        if (Array.isArray(rawItems))
            return rawItems;
        const length = Number(rawItems.length);
        if (!isFinite(length) || length < 0)
            return [];
        const resolved = [];
        for (let index = 0; index < Math.floor(length); index++)
            resolved.push(rawItems[index]);
        return resolved;
    }

    function formatPercentText(value) {
        return Math.round(Math.max(0, value) * 100) + "%";
    }

    function clamp01(value) {
        return Math.max(0, Math.min(1, value));
    }

    function brightnessStatusIcon(value) {
        if (value < 0.3)
            return statusIcon("brightnessLow");
        if (value < 0.7)
            return statusIcon("brightnessMedium");
        return statusIcon("brightnessHigh");
    }

    function refreshMissingValues() {
        if (currentBrightness < 0)
            SystemServices.requestBrightness();
        if (currentVolume < 0)
            SystemServices.requestVolume();
    }

    function updateCavaSubscription() {
        const active = playerCardActive;
        SystemServices.setCavaClientActive(systemServicesClientId, active);
        if (active)
            cavaLevels = SystemServices.cavaLevels;
    }

    function buildNormalizedSwipeItemIds(rawItems) {
        const source = listValues(rawItems);
        const resolved = [];
        const seen = {};
        for (let index = 0; index < source.length; index++) {
            const itemId = normalizeSwipeItemId(source[index]);
            if (itemId === "" || seen[itemId])
                continue;
            seen[itemId] = true;
            resolved.push(itemId);
        }
        return resolved;
    }

    function buildCustomSwipeItem(itemId) {
        switch (itemId) {
        case "volume":
            if (currentVolume < 0)
                return null;
            return {
                id: itemId,
                icon: isMuted ? statusIcon("mute") : statusIcon("volume"),
                iconKind: "glyph",
                text: formatPercentText(currentVolume)
            };
        case "brightness":
            if (currentBrightness < 0)
                return null;
            return {
                id: itemId,
                icon: brightnessStatusIcon(currentBrightness),
                iconKind: "glyph",
                text: formatPercentText(currentBrightness)
            };
        default:
            return null;
        }
    }

    function buildCustomSwipeItems(itemIds) {
        const source = listValues(itemIds);
        const resolved = [];
        for (let index = 0; index < source.length; index++) {
            const itemId = String(source[index] || "");
            if (itemId === "")
                continue;
            const nextItem = buildCustomSwipeItem(itemId);
            if (nextItem)
                resolved.push(nextItem);
        }
        return resolved;
    }

    function customSwipeItemsSignature(items) {
        const source = listValues(items);
        let signature = "";
        for (let index = 0; index < source.length; index++) {
            const item = source[index] || {};
            signature += String(item.id || "") + "\u001f" + String(item.kind || "") + "\u001f" + String(item.icon || "") + "\u001f" + String(item.iconKind || "") + "\u001f" + String(item.text || "") + "\u001f" + String(item.level === undefined ? "" : item.level) + "\u001f" + String(item.isCharging === undefined ? "" : item.isCharging) + "\u001e";
        }
        return signature;
    }

    function syncCustomLeftItems() {
        const nextItems = buildCustomSwipeItems(configuredLeftSwipeIds);
        const nextSignature = customSwipeItemsSignature(nextItems);
        if (nextSignature === _customLeftItemsSignature)
            return;
        _customLeftItemsSignature = nextSignature;
        customLeftItems = nextItems;
    }

    Qml.Timer {
        id: bluetoothVolumeSuppressionTimer
        interval: 2000
        onTriggered: root._bluetoothVolumeSuppressed = false
    }

    Qml.Timer {
        id: volumeDebounce
        interval: 16
        onTriggered: {
            if (root._bluetoothVolumeSuppressed)
                return;
            if (root._pendingVolType !== root._lastVolType || Math.abs(root._pendingVolVal - root._lastVolVal) > 0.001) {
                root._lastVolType = root._pendingVolType;
                root._lastVolVal = root._pendingVolVal;
                root.transientRequested(root._pendingVolType === "MUTE" ? root.statusIcon("mute") : root.statusIcon("volume"), root._pendingVolVal, "");
            }
        }
    }

    Qml.Timer {
        id: chargeNotificationDebounce
        interval: 2000
        repeat: false
        property string pendingStatus: ""
        onTriggered: {
            if (pendingStatus === root._lastChargeStatus)
                return;
            root._lastChargeStatus = pendingStatus;
            root.isCharging = (pendingStatus === "charging");
            if (pendingStatus === "charging") {
                root._lowBatteryNotified = false;
                root.transientRequested("\uf0e7", -1.0, "Charger connected");
            } else if (pendingStatus === "discharging") {
                root.transientRequested("\uf244", -1.0, "Charger disconnected");
            }
        }
    }

    Qml.Timer {
        id: brightnessDebounce
        interval: 16
        onTriggered: root.transientRequested(root.brightnessStatusIcon(root._pendingBrightnessValue), root._pendingBrightnessValue, "")
    }

    Connections {
        target: SystemServices

        function onBrightnessSnapshotReady(value, errorString) {
            if (errorString === "" && value >= 0)
                root.currentBrightness = root.clamp01(value);
        }

        function onVolumeSnapshotReady(value, muted, errorString) {
            if (errorString !== "" || value < 0)
                return;
            root.currentVolume = root.clamp01(value);
            root.isMuted = muted;
        }

        function onCavaLevelsChanged() {
            root.cavaLevels = SystemServices.cavaLevels;
        }
    }

    onMonitorFocusedChanged: {
        if (monitorFocused)
            refreshMissingValues();
    }

    Connections {
        target: SysBackend

        function onVolumeChanged(volPercentage, isMuted) {
            const nextVolType = isMuted ? "MUTE" : "VOL";
            const nextVolValue = root.clamp01(volPercentage / 100.0);
            const unchanged = root.isMuted === isMuted && Math.abs(root.currentVolume - nextVolValue) <= 0.001 && root._pendingVolType === nextVolType && Math.abs(root._pendingVolVal - nextVolValue) <= 0.001;
            if (unchanged)
                return;
            root._pendingVolType = nextVolType;
            root._pendingVolVal = nextVolValue;
            root.currentVolume = nextVolValue;
            root.isMuted = isMuted;
            volumeDebounce.restart();
        }

        function onBatteryChanged(capacity, statusString) {
            console.log("Battery:", capacity, statusString);

            root.batteryCapacity = capacity;

            const direction = (statusString === "Charging" || statusString === "Full") ? "charging" : "discharging";

            if (direction !== chargeNotificationDebounce.pendingStatus) {
                chargeNotificationDebounce.pendingStatus = direction;
                chargeNotificationDebounce.restart();
            }

            if (direction === "charging") {
                root._lowBatteryNotified = false;
                root._criticalBatteryActive = false;
                return;
            }

            const milestones = [25, 20, 15, 10];
            for (const m of milestones) {
                if (root.batteryAlerts && capacity <= m && !root._notifiedMilestones[m]) {
                    root._notifiedMilestones = Object.assign({}, root._notifiedMilestones, {
                        [m]: true
                    });
                    root.transientRequested("\uf244", capacity / 100.0, "Battery at " + m + "%");
                    break;
                }
            }

            if (root.batteryCriticalAlert && capacity <= root.batteryCriticalLevel) {
                root._criticalBatteryActive = true;
                root.criticalBatteryRequested("\uf244", capacity / 100.0, "Battery critically low — " + capacity + "%");
            }
        }

        function onBrightnessChanged(value) {
            root._pendingBrightnessValue = value;
            root.currentBrightness = value;
            brightnessDebounce.restart();
        }

        function onBluetoothChanged(isConnected) {
            root._bluetoothVolumeSuppressed = true;
            bluetoothVolumeSuppressionTimer.restart();
            if (isConnected)
                return;
            root.transientRequested(root.statusIcon("bluetooth"), -1.0, "Disconnected");
        }
    }

}
