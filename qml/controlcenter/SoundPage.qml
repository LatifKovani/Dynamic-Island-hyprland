import QtQuick
import QtQml as Qml
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import IslandBackend

// Sound detail page: pick output / input device, set their volume and per-app volumes.
// Talks to PipeWire directly (Quickshell.Services.Pipewire); default devices are switched with wpctl.
Item {
    id: root

    property string iconFontFamily: ""
    property string textFontFamily: ""
    property bool active: true

    readonly property bool sliderPressed: outSlider.pressed || inSlider.pressed || appSliderPressed
    property bool appSliderPressed: false

    readonly property string glyphVolume: "\u{F057E}"
    readonly property string glyphVolumeMuted: "\u{F0581}"
    readonly property string glyphMic: "\u{F036C}"
    readonly property string glyphMicMuted: "\u{F036D}"
    readonly property string glyphMonitor: "\u{F0379}"
    readonly property string glyphHeadphones: "\u{F02CB}"
    readonly property string glyphSpeaker: "\u{F04C3}"
    readonly property string glyphBluetooth: "\u{F00AF}"

    readonly property var allNodes: Pipewire.nodes ? Pipewire.nodes.values : []

    PwObjectTracker {
        objects: root.allNodes
    }

    function mediaClass(node) {
        return node && node.properties ? String(node.properties["media.class"] || "") : "";
    }
    readonly property var sinks: {
        const out = [];
        for (let i = 0; i < allNodes.length; i++) {
            const n = allNodes[i];
            if (n && !n.isStream && n.audio && mediaClass(n) === "Audio/Sink")
                out.push(n);
        }
        return out;
    }
    readonly property var sources: {
        const out = [];
        for (let i = 0; i < allNodes.length; i++) {
            const n = allNodes[i];
            if (n && !n.isStream && n.audio && mediaClass(n) === "Audio/Source")
                out.push(n);
        }
        return out;
    }
    readonly property var appStreams: {
        const out = [];
        for (let i = 0; i < allNodes.length; i++) {
            const n = allNodes[i];
            if (n && n.audio && mediaClass(n) === "Stream/Output/Audio")
                out.push(n);
        }
        return out;
    }

    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property var defaultSource: Pipewire.defaultAudioSource

    function nodeLabel(node) {
        if (!node)
            return "";
        const d = String(node.description || "");
        if (d.length > 0)
            return d;
        const nick = String(node.nickname || "");
        return nick.length > 0 ? nick : String(node.name || "Unknown");
    }
    function appLabel(node) {
        const p = node && node.properties ? node.properties : {};
        const name = String(p["application.name"] || "");
        if (name.length > 0)
            return name;
        return nodeLabel(node);
    }
    function sinkGlyph(node) {
        const probe = (String(node.name || "") + " " + String(node.description || "")).toLowerCase();
        if (probe.indexOf("bluez") >= 0 || probe.indexOf("bluetooth") >= 0)
            return glyphBluetooth;
        if (probe.indexOf("headphone") >= 0 || probe.indexOf("headset") >= 0)
            return glyphHeadphones;
        if (probe.indexOf("hdmi") >= 0 || probe.indexOf("displayport") >= 0 || probe.indexOf("dp ") >= 0)
            return glyphMonitor;
        return glyphSpeaker;
    }
    function isDefault(node, def) {
        return !!node && !!def && node.id === def.id;
    }
    function setDefault(node) {
        if (!node)
            return;
        setDefaultProcess.command = ["wpctl", "set-default", String(node.id)];
        setDefaultProcess.running = true;
    }
    function clamp01(v) {
        return Math.max(0, Math.min(1, v));
    }
    function setVolume(node, v) {
        if (node && node.audio)
            node.audio.volume = clamp01(v);
    }
    function toggleMute(node) {
        if (node && node.audio)
            node.audio.muted = !node.audio.muted;
    }

    Process {
        id: setDefaultProcess
        running: false
    }

    // ---- layout ------------------------------------------------------------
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
            spacing: 6

            SectionLabel {
                textFontFamily: root.textFontFamily
                text: "Output"
            }
            Repeater {
                model: root.sinks
                delegate: DeviceRow {
                    required property var modelData
                    width: content.width
                    iconFontFamily: root.iconFontFamily
                    textFontFamily: root.textFontFamily
                    label: root.nodeLabel(modelData)
                    glyph: root.sinkGlyph(modelData)
                    selected: root.isDefault(modelData, root.defaultSink)
                    onPicked: root.setDefault(modelData)
                }
            }
            Text {
                visible: root.sinks.length === 0
                text: "No output devices found"
                color: StyleTokens.textMuted
                font.pixelSize: 11
                font.family: root.textFontFamily
                leftPadding: 4
            }
            PageSlider {
                id: outSlider
                width: parent.width
                visible: !!root.defaultSink && !!root.defaultSink.audio
                iconText: root.defaultSink && root.defaultSink.audio && root.defaultSink.audio.muted ? root.glyphVolumeMuted : root.glyphVolume
                iconFontFamily: root.iconFontFamily
                textFontFamily: root.textFontFamily
                value: root.defaultSink && root.defaultSink.audio ? root.defaultSink.audio.volume : 0
                dimmed: !!(root.defaultSink && root.defaultSink.audio && root.defaultSink.audio.muted)
                onMoved: function (v) {
                    root.setVolume(root.defaultSink, v);
                }
                onIconClicked: root.toggleMute(root.defaultSink)
            }

            Item {
                width: 1
                height: 4
            }
            SectionLabel {
                textFontFamily: root.textFontFamily
                text: "Input"
            }
            Repeater {
                model: root.sources
                delegate: DeviceRow {
                    required property var modelData
                    width: content.width
                    iconFontFamily: root.iconFontFamily
                    textFontFamily: root.textFontFamily
                    label: root.nodeLabel(modelData)
                    glyph: root.glyphMic
                    selected: root.isDefault(modelData, root.defaultSource)
                    onPicked: root.setDefault(modelData)
                }
            }
            Text {
                visible: root.sources.length === 0
                text: "No input devices found"
                color: StyleTokens.textMuted
                font.pixelSize: 11
                font.family: root.textFontFamily
                leftPadding: 4
            }
            PageSlider {
                id: inSlider
                width: parent.width
                visible: !!root.defaultSource && !!root.defaultSource.audio
                iconText: root.defaultSource && root.defaultSource.audio && root.defaultSource.audio.muted ? root.glyphMicMuted : root.glyphMic
                iconFontFamily: root.iconFontFamily
                textFontFamily: root.textFontFamily
                value: root.defaultSource && root.defaultSource.audio ? root.defaultSource.audio.volume : 0
                dimmed: !!(root.defaultSource && root.defaultSource.audio && root.defaultSource.audio.muted)
                onMoved: function (v) {
                    root.setVolume(root.defaultSource, v);
                }
                onIconClicked: root.toggleMute(root.defaultSource)
            }

            Item {
                width: 1
                height: 4
                visible: root.appStreams.length > 0
            }
            SectionLabel {
                textFontFamily: root.textFontFamily
                visible: root.appStreams.length > 0
                text: "Apps"
            }
            Repeater {
                model: root.appStreams
                delegate: Rectangle {
                    id: appCard
                    required property var modelData
                    width: content.width
                    height: 62
                    radius: 14
                    color: StyleTokens.module

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.top: parent.top
                        anchors.topMargin: 9
                        text: root.appLabel(appCard.modelData)
                        color: StyleTokens.textPrimary
                        font.pixelSize: 12
                        font.family: root.textFontFamily
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    PageSlider {
                        id: appSlider
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 8
                        iconText: appCard.modelData.audio && appCard.modelData.audio.muted ? root.glyphVolumeMuted : root.glyphVolume
                        iconFontFamily: root.iconFontFamily
                        textFontFamily: root.textFontFamily
                        value: appCard.modelData.audio ? appCard.modelData.audio.volume : 0
                        dimmed: !!(appCard.modelData.audio && appCard.modelData.audio.muted)
                        onMoved: function (v) {
                            root.setVolume(appCard.modelData, v);
                        }
                        onIconClicked: root.toggleMute(appCard.modelData)
                        onPressedChanged: root.appSliderPressed = pressed
                        Component.onDestruction: {
                            if (pressed)
                                root.appSliderPressed = false;
                        }
                    }
                }
            }
        }
    }
}
