pragma Singleton
import QtQuick
import Quickshell
import "../theme"

// Colours and metrics for the settings window.
Singleton {
    readonly property color window: "#0b0b0b"
    readonly property color panel: "#151515"
    readonly property color panelRaised: "#1d1d1d"
    readonly property color border: "#262626"
    readonly property color text: "#e8e8e8"
    readonly property color muted: "#8b8b8b"
    readonly property color accent: TideTheme.accent
    readonly property color accentText: "#0d1a08"
    readonly property color track: "#2c2c2c"
    readonly property color danger: "#e0645c"
}
