pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The active colour theme, read live from ~/.config/tide-theme/current.json.
// That file is written by scripts/tide-theme whenever a theme is applied, so
// everything bound to these properties recolours the moment a theme changes.
// If the file is missing the defaults below reproduce the original look.
Singleton {
    id: root

    readonly property string stateDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/tide-theme"
    readonly property string statePath: stateDir + "/current.json"

    property var data: ({})
    readonly property var palette: (data && data.colors) ? data.colors : ({})

    function pick(key, fallback) {
        const v = palette[key];
        return v ? v : fallback;
    }

    // alpha helpers: a is 0..1
    function withAlpha(col, a) {
        return Qt.rgba(col.r, col.g, col.b, a);
    }
    function fgA(a) {
        return Qt.rgba(fg.r, fg.g, fg.b, a);
    }

    readonly property string id: (data && data.id) ? data.id : ""
    readonly property string name: (data && data.name) ? data.name : "Default"

    // the island itself
    // the pill is always black, themes only recolour accents and text
    readonly property color pill: "#000000"
    readonly property color fg: pick("island_fg", "#ffffff")
    readonly property color fgDim: pick("fg_dim", "#8e8e93")
    readonly property color surface: pick("bg_alt", "#1a1a1a")
    readonly property color terminalBg: pick("bg", "#000000")

    // control center surfaces, derived from the theme text colour so they follow the active theme
    readonly property color card: fgA(0.075)
    readonly property color cardHover: fgA(0.12)
    readonly property color cardBorder: fgA(0.07)
    readonly property color track: Qt.rgba(0, 0, 0, 0.45)
    readonly property color textOnAccent: "#0b0b0b"

    // accents
    readonly property color accent: pick("accent", "#60a5fa")
    readonly property color accent2: pick("accent2", "#ff9f0a")
    readonly property color red: pick("red", "#ff453a")
    readonly property color green: pick("green", "#30d158")
    readonly property color yellow: pick("yellow", "#f4c542")
    readonly property color blue: pick("blue", "#0a84ff")
    readonly property color magenta: pick("magenta", "#c24bff")
    readonly property color cyan: pick("cyan", "#64d2ff")
    readonly property color orange: pick("orange", "#ff9f0a")

    function apply(raw) {
        try {
            const parsed = JSON.parse(raw);
            if (parsed && parsed.colors)
                root.data = parsed;
        } catch (e) {
            // the file is rewritten in place, so a half-written read can happen; the next change event fixes it
        }
    }

    FileView {
        path: root.statePath
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.apply(text())
    }
}
