import QtQuick
import "../theme"
import Quickshell.Widgets

// Compact "timer owns the bar" capsule: mascot, countdown, mode badge and a progress hairline.
// Drop a GIF/PNG at assets/timer-mascot.gif to get an animated mascot; without it a clock icon is shown.
Item {
    id: root

    property string iconFontFamily: ""
    property string textFontFamily: ""
    property int remaining: 0
    property int total: 1
    property bool running: false
    property string mode: "focus"
    property url mascotSource: Qt.resolvedUrl("../../assets/timer-mascot.gif")

    readonly property color accent: mode === "focus" ? TideTheme.orange : mode === "short" ? TideTheme.green : TideTheme.blue
    readonly property string badgeText: !running ? "PAUSED" : mode === "focus" ? "FOCUS" : mode === "short" ? "BREAK" : "TIMER"
    readonly property real progress: Math.max(0, Math.min(1, 1 - remaining / Math.max(1, total)))

    anchors.fill: parent

    function formatTime(secs) {
        const h = Math.floor(secs / 3600);
        const m = Math.floor((secs % 3600) / 60);
        const s = secs % 60;
        const mm = (h > 0 && m < 10 ? "0" : "") + m;
        return (h > 0 ? h + ":" : "") + mm + ":" + (s < 10 ? "0" : "") + s;
    }

    ClippingRectangle {
        id: mascotBox
        x: 9
        y: (parent.height - 22) / 2 - 1
        width: 22
        height: 22
        radius: 6
        color: TideTheme.fgA(0.08)

        AnimatedImage {
            id: mascot
            anchors.fill: parent
            source: root.mascotSource
            fillMode: Image.PreserveAspectCrop
            playing: root.running
            asynchronous: true
            cache: true
        }

        Text {
            anchors.centerIn: parent
            visible: mascot.status !== Image.Ready
            text: "\uf017"
            font.family: root.iconFontFamily
            font.pixelSize: 12
            color: root.accent
        }
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        text: root.formatTime(root.remaining)
        color: root.running ? TideTheme.fg : TideTheme.fgA(0.6)
        font.family: root.textFontFamily
        font.pixelSize: 14
        font.weight: Font.Bold
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 9
        y: (parent.height - height) / 2 - 1
        height: 16
        width: badge.implicitWidth + 14
        radius: 8
        color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
        border.width: 1
        border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)

        Text {
            id: badge
            anchors.centerIn: parent
            text: root.badgeText
            color: root.accent
            font.family: root.textFontFamily
            font.pixelSize: 8
            font.weight: Font.Bold
            font.letterSpacing: 0.4
        }
    }

    // progress hairline
    Rectangle {
        x: 10
        width: parent.width - 20
        y: parent.height - 5
        height: 2
        radius: 1
        color: TideTheme.fgA(0.12)

        Rectangle {
            width: parent.width * root.progress
            height: parent.height
            radius: 1
            color: root.accent
            Behavior on width {
                NumberAnimation {
                    duration: 900
                    easing.type: Easing.Linear
                }
            }
        }
    }
}
