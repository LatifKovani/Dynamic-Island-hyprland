import QtQuick
import QtQml as Qml
import Quickshell
import Quickshell.Io
import IslandBackend

// Display detail page: per-monitor brightness, scale, resolution / refresh rate, and Night Light.
//  - monitor layout comes from `hyprctl monitors -j`, changes are applied at runtime with `hyprctl eval` (Lua config)
//  - internal panels (eDP / LVDS / DSI) use brightnessctl, external monitors use ddcutil (DDC/CI) when available
//  - Night Light state lives in the control center (`provider`), this page only edits it
Item {
    id: root

    property var provider: null
    property string iconFontFamily: ""
    property string textFontFamily: ""

    readonly property bool sliderPressed: brightPressed || nightPressed
    property bool brightPressed: false
    property bool nightPressed: false

    readonly property string glyphBrightness: "\u{F00DF}"
    readonly property string glyphMonitor: "\u{F0379}"
    readonly property string glyphMoon: "\uf186"
    readonly property var scaleChoices: [1.0, 1.25, 1.5, 1.75, 2.0]
    readonly property int nightMin: 2500
    readonly property int nightMax: 6500

    property var monitors: []
    // name -> { kind: "internal" | "ddc" | "none", value: 0..1, display: ddcutil display number, max: vcp max }
    property var brightness: ({})
    property string expandedMonitor: ""
    property bool monitorsLoaded: false

    // ---- helpers ----------------------------------------------------------
    function isInternal(name) {
        return /^(eDP|LVDS|DSI)/i.test(String(name));
    }
    function scaleLabel(s) {
        return Number(s).toFixed(2).replace(/0$/, "") + "\u00d7";
    }
    function hz(rate) {
        return Math.round(Number(rate)) + " Hz";
    }
    function modeLabel(m) {
        return m.width + "\u00d7" + m.height + " @ " + hz(m.refreshRate);
    }
    function currentModeString(m) {
        return m.width + "x" + m.height + "@" + Number(m.refreshRate).toFixed(2);
    }
    // "2560x1440@144.00Hz" -> { spec: "2560x1440@144.00", label: "2560×1440 @ 144 Hz", pixels, rate }
    function parseModes(m) {
        const seen = {};
        const out = [];
        const list = m.availableModes || [];
        for (let i = 0; i < list.length; i++) {
            const match = String(list[i]).match(/^(\d+)x(\d+)@([\d.]+)Hz$/);
            if (!match)
                continue;
            const w = parseInt(match[1]);
            const h = parseInt(match[2]);
            const r = parseFloat(match[3]);
            const key = w + "x" + h + "@" + Math.round(r);
            if (seen[key])
                continue;
            seen[key] = true;
            out.push({
                spec: w + "x" + h + "@" + r.toFixed(2),
                label: w + "\u00d7" + h + " @ " + Math.round(r) + " Hz",
                pixels: w * h,
                rate: r,
                w: w,
                h: h
            });
        }
        out.sort(function (a, b) {
            return b.pixels !== a.pixels ? b.pixels - a.pixels : b.rate - a.rate;
        });
        return out;
    }
    function isCurrentMode(m, mode) {
        return m.width === mode.w && m.height === mode.h && Math.round(Number(m.refreshRate)) === Math.round(mode.rate);
    }
    function setBrightnessInfo(name, patch) {
        const next = Object.assign({}, brightness);
        next[name] = Object.assign({
            kind: "none",
            value: 0,
            display: -1,
            max: 100
        }, next[name] || {}, patch);
        brightness = next;
    }

    // ---- monitors ---------------------------------------------------------
    function refresh() {
        if (!monitorsProc.running)
            monitorsProc.running = true;
    }
    function applyMonitor(m, modeSpec, scale) {
        let spec = m.name + "," + modeSpec + "," + m.x + "x" + m.y + "," + Number(scale).toFixed(2);
        if (m.transform)
            spec += ",transform," + m.transform;
        queueApply(spec);
    }
    function setScale(m, scale) {
        if (Math.abs(Number(m.scale) - scale) < 0.01)
            return;
        applyMonitor(m, currentModeString(m), scale);
    }
    function setMode(m, mode) {
        if (isCurrentMode(m, mode))
            return;
        applyMonitor(m, mode.spec, m.scale);
    }
    property string pendingApply: ""
    // Lua configs reject `hyprctl keyword`, so the rule goes through `hyprctl eval`.
    // spec = "name,mode,XxY,scale[,transform,N]"
    function applyCommand(spec) {
        const p = spec.split(",");
        let lua = "hl.monitor({ output = \"" + p[0] + "\", mode = \"" + p[1] + "\", position = \"" + p[2] + "\", scale = " + p[3];
        if (p.length >= 6)
            lua += ", transform = " + p[5];
        lua += " })";
        return ["hyprctl", "eval", lua];
    }
    function queueApply(spec) {
        if (applyProc.running) {
            pendingApply = spec;
            return;
        }
        applyProc.command = applyCommand(spec);
        applyProc.running = true;
    }

    Process {
        id: monitorsProc
        command: ["hyprctl", "monitors", "-j"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                let parsed = [];
                try {
                    parsed = JSON.parse(text);
                } catch (e) {
                    parsed = [];
                }
                const list = [];
                for (let i = 0; i < parsed.length; i++)
                    if (!parsed[i].disabled)
                        list.push(parsed[i]);
                root.monitors = list;
                root.monitorsLoaded = true;
                root.probeBrightness();
            }
        }
    }
    Process {
        id: applyProc
        running: false
        onExited: {
            if (root.pendingApply !== "") {
                const next = root.pendingApply;
                root.pendingApply = "";
                applyProc.command = root.applyCommand(next);
                applyProc.running = true;
            } else {
                monitorRefreshTimer.restart();
            }
        }
    }
    Qml.Timer {
        id: monitorRefreshTimer
        interval: 450
        repeat: false
        onTriggered: root.refresh()
    }

    // ---- brightness -------------------------------------------------------
    property bool ddcDetected: false
    property var ddcDisplays: ({})

    function probeBrightness() {
        let needDdc = false;
        for (let i = 0; i < monitors.length; i++) {
            const name = monitors[i].name;
            const info = brightness[name];
            if (info && info.kind !== "none" && info.probed)
                continue;
            if (isInternal(name)) {
                setBrightnessInfo(name, {
                    kind: "internal",
                    probed: true
                });
                blReadProc.running = true;
            } else {
                needDdc = true;
            }
        }
        if (needDdc) {
            if (!ddcDetected) {
                if (!ddcDetectProc.running)
                    ddcDetectProc.running = true;
            } else {
                assignDdcDisplays();
            }
        }
    }
    function assignDdcDisplays() {
        for (let i = 0; i < monitors.length; i++) {
            const name = monitors[i].name;
            if (isInternal(name))
                continue;
            const existing = brightness[name];
            if (existing && existing.probed)
                continue;
            const display = ddcDisplays[name];
            if (display !== undefined) {
                setBrightnessInfo(name, {
                    kind: "ddc",
                    display: display,
                    probed: true
                });
                enqueueDdc({
                    type: "get",
                    name: name,
                    display: display
                });
            } else {
                setBrightnessInfo(name, {
                    kind: "none",
                    probed: true
                });
            }
        }
    }
    function parseDdcDetect(text) {
        const map = {};
        const blocks = String(text).split(/\n(?=Display \d+)/);
        for (let i = 0; i < blocks.length; i++) {
            const dm = blocks[i].match(/^Display (\d+)/m);
            const cm = blocks[i].match(/DRM[ _]connector:\s*(\S+)/i);
            if (dm && cm)
                map[cm[1].replace(/^card\d+-/, "")] = parseInt(dm[1]);
        }
        return map;
    }

    Process {
        id: ddcDetectProc
        command: ["ddcutil", "detect", "--brief"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                root.ddcDisplays = root.parseDdcDetect(text);
                root.ddcDetected = true;
                root.assignDdcDisplays();
            }
        }
        onExited: function (exitCode) {
            if (!root.ddcDetected && exitCode !== 0) {
                root.ddcDetected = true;
                root.assignDdcDisplays();
            }
        }
    }

    // internal panel via brightnessctl
    function internalMonitorName() {
        for (let i = 0; i < monitors.length; i++)
            if (isInternal(monitors[i].name))
                return monitors[i].name;
        return "";
    }
    Process {
        id: blReadProc
        command: ["brightnessctl", "-m"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = String(text).trim().split(",");
                const cur = parseFloat(parts[2]);
                const max = parseFloat(parts[4]);
                const name = root.internalMonitorName();
                if (name !== "" && max > 0)
                    root.setBrightnessInfo(name, {
                        kind: "internal",
                        value: cur / max,
                        probed: true
                    });
            }
        }
    }
    property real pendingInternal: -1
    Process {
        id: blSetProc
        running: false
        onExited: {
            if (root.pendingInternal >= 0)
                blApplyTimer.restart();
        }
    }
    Qml.Timer {
        id: blApplyTimer
        interval: 55
        repeat: false
        onTriggered: {
            if (blSetProc.running || root.pendingInternal < 0)
                return;
            const pct = Math.max(1, Math.round(root.pendingInternal * 100));
            root.pendingInternal = -1;
            blSetProc.command = ["brightnessctl", "set", pct + "%"];
            blSetProc.running = true;
        }
    }

    // external monitors via ddcutil (slow, so one job at a time, applied on release)
    property var ddcQueue: []
    property var ddcJob: null
    function enqueueDdc(job) {
        const q = ddcQueue.filter(function (j) {
            return !(j.type === job.type && j.name === job.name && job.type === "set");
        });
        q.push(job);
        ddcQueue = q;
        runNextDdc();
    }
    function runNextDdc() {
        if (ddcJob !== null || ddcQueue.length === 0)
            return;
        const q = ddcQueue.slice();
        const job = q.shift();
        ddcQueue = q;
        ddcJob = job;
        if (job.type === "get")
            ddcProc.command = ["ddcutil", "--display", String(job.display), "getvcp", "10", "--brief"];
        else
            ddcProc.command = ["ddcutil", "--display", String(job.display), "setvcp", "10", String(job.target), "--noverify"];
        ddcProc.running = true;
    }
    function finishDdc(text) {
        const job = ddcJob;
        if (job === null)
            return;
        ddcJob = null;
        if (job.type === "get") {
            const match = String(text).match(/VCP\s+10\s+C\s+(\d+)\s+(\d+)/);
            if (match) {
                const cur = parseInt(match[1]);
                const max = Math.max(1, parseInt(match[2]));
                setBrightnessInfo(job.name, {
                    kind: "ddc",
                    value: cur / max,
                    max: max
                });
            } else {
                setBrightnessInfo(job.name, {
                    kind: "none"
                });
            }
        }
        runNextDdc();
    }
    Process {
        id: ddcProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.finishDdc(text)
        }
        onExited: {
            ddcExitTimer.job = root.ddcJob;
            ddcExitTimer.restart();
        }
    }
    // if the stream-finished signal never arrives (failed start), don't wedge the queue
    Qml.Timer {
        id: ddcExitTimer
        property var job: null
        interval: 250
        repeat: false
        onTriggered: {
            if (job !== null && root.ddcJob === job)
                root.finishDdc("");
        }
    }

    function moveBrightness(name, v) {
        const info = brightness[name];
        if (!info || info.kind === "none")
            return;
        setBrightnessInfo(name, {
            value: v
        });
        if (info.kind === "internal") {
            pendingInternal = v;
            blApplyTimer.restart();
        }
    }
    function commitBrightness(name) {
        const info = brightness[name];
        if (!info)
            return;
        if (info.kind === "ddc")
            enqueueDdc({
                type: "set",
                name: name,
                display: info.display,
                target: Math.round(info.value * info.max)
            });
    }

    // ---- night light --------------------------------------------------------
    readonly property real nightValue: provider ? Math.max(0, Math.min(1, (provider.nightLightTemperature - nightMin) / (nightMax - nightMin))) : 0.5
    function moveNight(v) {
        if (!provider)
            return;
        const kelvin = Math.round((nightMin + v * (nightMax - nightMin)) / 100) * 100;
        provider.setNightLightTemperature(kelvin, false);
    }
    function commitNight() {
        if (provider)
            provider.setNightLightTemperature(provider.nightLightTemperature, true);
    }

    Component.onCompleted: refresh()

    // ---- UI ---------------------------------------------------------------
    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight + 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height && !root.sliderPressed

        Column {
            id: content
            width: flick.width
            spacing: 10

            Text {
                visible: root.monitorsLoaded && root.monitors.length === 0
                text: "No monitors reported by Hyprland"
                color: StyleTokens.textMuted
                font.pixelSize: 11
                font.family: root.textFontFamily
                leftPadding: 4
            }

            Repeater {
                model: root.monitors
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property var info: root.brightness[modelData.name] || null
                    readonly property var modes: root.parseModes(modelData)
                    readonly property bool expanded: root.expandedMonitor === modelData.name

                    width: content.width
                    height: inner.implicitHeight + 24
                    radius: 20
                    color: StyleTokens.module

                    Column {
                        id: inner
                        x: 12
                        y: 12
                        width: parent.width - 24
                        spacing: 8

                        Item {
                            width: parent.width
                            height: 30

                            Rectangle {
                                id: monBadge
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                radius: 13
                                color: card.modelData.focused ? StyleTokens.accent : StyleTokens.track
                                Text {
                                    anchors.centerIn: parent
                                    text: root.glyphMonitor
                                    color: card.modelData.focused ? StyleTokens.module : StyleTokens.textSecondary
                                    font.pixelSize: 14
                                    font.family: root.iconFontFamily
                                }
                            }
                            Column {
                                anchors.left: monBadge.right
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1
                                Text {
                                    text: card.modelData.name
                                    color: StyleTokens.textPrimaryBright
                                    font.pixelSize: 12
                                    font.family: root.textFontFamily
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: card.modelData.width + "\u00d7" + card.modelData.height + "  \u00b7  " + root.hz(card.modelData.refreshRate) + "  \u00b7  " + root.scaleLabel(card.modelData.scale)
                                    color: StyleTokens.textMuted
                                    font.pixelSize: 10
                                    font.family: root.textFontFamily
                                }
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                visible: card.modelData.focused
                                text: "focused"
                                color: StyleTokens.accent
                                font.pixelSize: 10
                                font.family: root.textFontFamily
                                font.weight: Font.Medium
                            }
                        }

                        PageSlider {
                            width: parent.width
                            iconText: root.glyphBrightness
                            iconFontFamily: root.iconFontFamily
                            textFontFamily: root.textFontFamily
                            value: card.info ? card.info.value : 0
                            dimmed: !card.info || card.info.kind === "none"
                            valueText: card.info && card.info.kind === "none" ? "n/a" : ""
                            onMoved: function (v) {
                                root.moveBrightness(card.modelData.name, v);
                            }
                            onCommitted: root.commitBrightness(card.modelData.name)
                            onPressedChanged: root.brightPressed = pressed
                            Component.onDestruction: {
                                if (pressed)
                                    root.brightPressed = false;
                            }
                        }

                        Row {
                            spacing: 6
                            Repeater {
                                model: root.scaleChoices
                                delegate: Rectangle {
                                    id: chip
                                    required property real modelData
                                    readonly property bool selected: Math.abs(Number(card.modelData.scale) - modelData) < 0.01
                                    width: (inner.width - 4 * 6) / 5
                                    height: 26
                                    radius: 13
                                    color: selected ? StyleTokens.accent : (chipMouse.containsMouse ? StyleTokens.moduleHover : StyleTokens.track)
                                    Behavior on color {
                                        ColorAnimation {
                                            duration: StyleTokens.durationFast
                                        }
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        text: root.scaleLabel(chip.modelData)
                                        color: chip.selected ? StyleTokens.module : StyleTokens.textPrimary
                                        font.pixelSize: 11
                                        font.family: root.textFontFamily
                                        font.weight: Font.DemiBold
                                    }
                                    MouseArea {
                                        id: chipMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.setScale(card.modelData, chip.modelData)
                                    }
                                }
                            }
                        }

                        Item {
                            width: parent.width
                            height: 24
                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Resolution"
                                color: StyleTokens.textMuted
                                font.pixelSize: 10
                                font.family: root.textFontFamily
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.modeLabel(card.modelData) + "   " + (card.expanded ? "\u2039" : "\u203a")
                                color: StyleTokens.textPrimary
                                font.pixelSize: 11
                                font.family: root.textFontFamily
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.expandedMonitor = card.expanded ? "" : card.modelData.name
                            }
                        }

                        Column {
                            width: parent.width
                            spacing: 4
                            visible: card.expanded
                            Repeater {
                                model: card.expanded ? card.modes : []
                                delegate: DeviceRow {
                                    required property var modelData
                                    width: inner.width
                                    height: 30
                                    baseColor: StyleTokens.track
                                    hoverColor: StyleTokens.moduleHover
                                    selectedColor: StyleTokens.cardFillActive
                                    iconFontFamily: root.iconFontFamily
                                    textFontFamily: root.textFontFamily
                                    label: modelData.label
                                    selected: root.isCurrentMode(card.modelData, modelData)
                                    onPicked: root.setMode(card.modelData, modelData)
                                }
                            }
                        }
                    }
                }
            }

            // Night Light
            Rectangle {
                id: nightCard
                width: content.width
                height: nightInner.implicitHeight + 24
                radius: 20
                color: StyleTokens.module

                Column {
                    id: nightInner
                    x: 12
                    y: 12
                    width: parent.width - 24
                    spacing: 8

                    Item {
                        width: parent.width
                        height: 30
                        Rectangle {
                            id: moonBadge
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 26
                            height: 26
                            radius: 13
                            color: root.provider && root.provider.nightLightEnabled ? StyleTokens.accent : StyleTokens.track
                            Text {
                                anchors.centerIn: parent
                                text: root.glyphMoon
                                color: root.provider && root.provider.nightLightEnabled ? StyleTokens.module : StyleTokens.textSecondary
                                font.pixelSize: 13
                                font.family: root.iconFontFamily
                            }
                        }
                        Column {
                            anchors.left: moonBadge.right
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            Text {
                                text: "Night Light"
                                color: StyleTokens.textPrimaryBright
                                font.pixelSize: 12
                                font.family: root.textFontFamily
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: (root.provider ? root.provider.nightLightTemperature : 0) + " K"
                                color: StyleTokens.textMuted
                                font.pixelSize: 10
                                font.family: root.textFontFamily
                            }
                        }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 40
                            height: 24
                            radius: 12
                            readonly property bool on: !!(root.provider && root.provider.nightLightEnabled)
                            color: on ? StyleTokens.accent : StyleTokens.switchOff
                            opacity: root.provider && root.provider.nightLightBusy ? 0.5 : 1
                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                            Rectangle {
                                width: 18
                                height: 18
                                radius: 9
                                y: 3
                                x: parent.on ? 19 : 3
                                color: StyleTokens.white
                                Behavior on x {
                                    NumberAnimation {
                                        duration: 140
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: !!root.provider && !root.provider.nightLightBusy
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.provider.toggleNightLight()
                            }
                        }
                    }

                    PageSlider {
                        width: parent.width
                        showPercent: false
                        iconText: root.glyphMoon
                        iconFontFamily: root.iconFontFamily
                        textFontFamily: root.textFontFamily
                        value: root.nightValue
                        onMoved: function (v) {
                            root.moveNight(v);
                        }
                        onCommitted: root.commitNight()
                        onPressedChanged: root.nightPressed = pressed
                    }
                }
            }
        }
    }
}
