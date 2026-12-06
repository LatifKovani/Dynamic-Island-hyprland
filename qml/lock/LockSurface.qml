import QtQuick
import QtQuick.Effects
import Quickshell
import "../theme"
import "../settings"
import IslandBackend

// One lock screen per monitor:
//   dimmed wallpaper, one huge frosted-glass clock, a small black Dynamic-Island pill with a padlock.
//   Nothing else is visible until you type: then a glass password field slides in.
FocusScope {
    id: root

    required property var context
    property string screenName: ""

    // the clock needs a heavy rounded face; the first installed family wins
    readonly property var clockFonts: ["SF Pro Rounded", "Nunito", "M PLUS Rounded 1c", "Varela Round", "SF Pro Display", "Inter"]
    readonly property var textFonts: ["SF Pro Text", "SF Pro Display", "SF Pro", "Inter"]

    // font.families is missing on older Qt, so pick the first installed family
    function pickFont(list) {
        const installed = Qt.fontFamilies();
        for (let i = 0; i < list.length; i++) {
            if (installed.indexOf(list[i]) !== -1)
                return list[i];
        }
        return "sans-serif";
    }
    readonly property string clockFont: pickFont(clockFonts)
    readonly property string textFont: pickFont(textFonts)

    readonly property int clockPx: Math.round(height * 0.27)
    readonly property int clockSpacing: -Math.round(height * 0.004)

    // ---- animation drivers ----
    property real enter: 0        // 0 -> 1 when the screen locks
    property real leave: 0        // 0 -> 1 when it unlocks
    property real island: 0       // the pill grows out of a dot (overshoots past 1 for the spring)
    property real open: 1         // padlock shackle: 1 = open, 0 = closed
    property real squish: 0       // little "click" when the lock shuts
    property real expand: 0       // pill stretches to show "Unlocked"
    property real sweep: 0        // light glint travelling across the clock
    property real pillShake: 0
    property real fieldShake: 0
    property real failTint: 0
    property bool errorShown: false
    property real fieldProg: fieldOn ? 1 : 0

    // number of dots the row is laid out for; only updated while there is something typed,
    // so the dots fade out in place when the password is cleared
    property int layoutCount: 0

    readonly property real dim: enter * (1 - leave)
    readonly property bool fieldOn: root.context.password.length > 0 || errorShown
    readonly property string wallpaperPath: root.context.wallpaperFor(root.screenName)
    readonly property bool wallReady: wall.status === Image.Ready

    focus: true

    Behavior on fieldProg {
        NumberAnimation {
            duration: 320
            easing.type: Easing.OutCubic
        }
    }

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }
    readonly property string timeText: Qt.formatTime(sysClock.date, UiSettings.clock24h ? "HH:mm" : "h:mm")

    // ---- keyboard: nothing is shown until the first key ----
    Keys.onPressed: event => {
        const ctx = root.context;
        if (ctx.unlocking) {
            event.accepted = true;
            return;
        }
        const k = event.key;
        const mods = event.modifiers;
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            ctx.submit();
        } else if (k === Qt.Key_Backspace) {
            ctx.backspace();
        } else if (k === Qt.Key_Escape || ((mods & Qt.ControlModifier) && k === Qt.Key_U)) {
            ctx.clear();
        } else if (event.text.length === 1 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127 && !(mods & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            ctx.append(event.text);
        } else {
            return;
        }
        idleTimer.restart();
        event.accepted = true;
    }

    // forget a half-typed password after a while
    Timer {
        id: idleTimer
        interval: 10000
        onTriggered: root.context.clear()
    }
    Timer {
        id: errorTimer
        interval: 2200
        onTriggered: root.errorShown = false
    }

    Connections {
        target: root.context

        function onFailed(source) {
            root.errorShown = true;
            errorTimer.restart();
            failAnim.restart();
            if (source === "password")
                fieldShakeAnim.restart();
        }
        function onSucceeded(source) {
            idleTimer.stop();
            errorTimer.stop();
            root.errorShown = false;
            unlockAnim.start();
        }
        function onPasswordChanged() {
            const n = root.context.password.length;
            if (n > 0)
                root.layoutCount = Math.min(n, 18);
            bumpAnim.restart();
        }
    }

    // ================= wallpaper =================
    Rectangle {
        anchors.fill: parent
        color: "#050507"
    }

    Image {
        id: wall
        anchors.fill: parent
        source: root.wallpaperPath !== "" ? "file://" + root.wallpaperPath : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        source: wall
        visible: root.wallReady
        opacity: root.wallReady ? 1 : 0
        brightness: -0.34 * root.dim
        saturation: -0.08 * root.dim
        blurEnabled: root.enter < 0.99
        blur: (1 - root.enter) * 0.85
        blurMax: 40
        scale: 1 + 0.06 * (1 - root.enter) + 0.05 * root.leave

        Behavior on opacity {
            NumberAnimation {
                duration: 400
            }
        }
    }

    // soft vignette so the glass has something to sit on
    Rectangle {
        anchors.fill: parent
        opacity: root.dim
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.30) }
            GradientStop { position: 0.32; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 0.68; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.38) }
        }
    }

    // ================= clock: flat frosted glass =================
    // One crisp grey set of digits, with the wallpaper's colours bleeding softly through them.
    // The colour tint is clipped by the glyph shape (rendered at 2x and filtered down, so the
    // edges are smooth), and the whole clock is faded only, never resampled, at rest.

    // glyph shape used as the mask, supersampled for clean rounded edges
    Item {
        id: glyphMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, width * 2), Math.max(1, height * 2))

        Text {
            anchors.centerIn: parent
            text: root.timeText
            color: "white"
            renderType: Text.QtRendering
            font.family: root.clockFont
            font.pixelSize: root.clockPx
            font.weight: Font.Black
            font.letterSpacing: root.clockSpacing
        }
    }

    // the wallpaper seen slightly magnified, as if refracted by the glass
    Item {
        id: lens
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true

        ShaderEffectSource {
            anchors.fill: parent
            sourceItem: wall
            smooth: true
            scale: 1.045
        }
    }

    Item {
        id: clockGroup
        anchors.fill: parent
        scale: (1.1 - 0.1 * root.enter) * (1 + 0.1 * root.leave)
        opacity: root.enter * (1 - root.leave)

        // flat frosted grey digits
        Text {
            visible: root.wallReady
            anchors.centerIn: parent
            text: root.timeText
            color: "#c4c1bc"
            renderType: Text.QtRendering
            font.family: root.clockFont
            font.pixelSize: root.clockPx
            font.weight: Font.Black
            font.letterSpacing: root.clockSpacing
            opacity: 0.86
        }

        // wallpaper colours, blurred, only inside the digits
        MultiEffect {
            anchors.fill: parent
            visible: root.wallReady
            source: lens
            maskEnabled: true
            maskSource: glyphMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.0
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            brightness: 0.38
            contrast: -0.1
            saturation: 1.5
            opacity: 0.55
        }

        // plain fallback when there is no wallpaper to sample
        Text {
            visible: !root.wallReady
            anchors.centerIn: parent
            text: root.timeText
            color: "#d8d8d2"
            renderType: Text.QtRendering
            font.family: root.clockFont
            font.pixelSize: root.clockPx
            font.weight: Font.Black
            font.letterSpacing: root.clockSpacing
            opacity: 0.9
        }
    }

    // ================= Dynamic Island pill =================
    // Plain black, exactly like the pill on the desktop: no border, no sheen, no green.
    Rectangle {
        id: pill
        readonly property color lockColor: Qt.tint(TideTheme.fg, Qt.rgba(TideTheme.red.r, TideTheme.red.g, TideTheme.red.b, root.failTint * 0.9))
        readonly property real iconShow: Math.max(0, Math.min(1, (root.island - 0.45) * 2.2))

        // grows out of a dot, overshoots, settles (88 x 34); then stretches for "Unlocked" (~150 wide)
        width: 22 + 66 * root.island + 62 * root.expand
        height: 16 + 18 * Math.min(root.island, 1.0) + 2 * Math.max(0, root.island - 1) + 3 * root.expand
        x: (root.width - width) / 2 + root.pillShake
        y: Math.round(root.height * 0.043) - 10 * root.leave
        radius: height / 2
        color: "black"
        opacity: root.enter * (1 - root.leave * 0.9)

        Row {
            anchors.centerIn: parent
            spacing: 9 * root.expand
            opacity: pill.iconShow

            // same glyphs as LockUnlockLayer.qml: \uF023 locked, \uf2fc unlocked
            Text {
                id: lockIcon
                anchors.verticalCenter: parent.verticalCenter
                text: root.expand > 0.05 ? "\uf2fc" : "\uF023"
                font.family: UserConfig.iconFontFamily
                font.pixelSize: 16
                color: pill.lockColor
                scale: (0.8 + 0.2 * pill.iconShow) * (1 - 0.12 * root.squish)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: implicitWidth * root.expand
                clip: true
                opacity: Math.max(0, Math.min(1, (root.expand - 0.5) * 2))
                text: "Unlocked"
                color: TideTheme.fg
                font.family: root.textFont
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }
    }

    // ================= password field (only while typing): macOS-style pill =================
    property real bump: 0

    SequentialAnimation {
        id: bumpAnim
        NumberAnimation { target: root; property: "bump"; to: 1; duration: 80; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "bump"; to: 0; duration: 320; easing.type: Easing.OutCubic }
    }

    Item {
        id: field
        width: 240
        height: 38
        x: (root.width - width) / 2 + root.fieldShake
        y: Math.round(root.height * 0.5 + root.height * 0.14 + 70) + (1 - root.fieldProg) * 16
        opacity: root.fieldProg * (1 - root.leave)
        scale: (0.94 + 0.06 * root.fieldProg) * (1 + 0.012 * root.bump)
        visible: opacity > 0.01

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.16 + 0.03 * root.bump)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.24)
        }

        // placeholder: also the hint for the fingerprint reader
        Text {
            anchors.centerIn: parent
            text: root.context.fingerprintAvailable ? "Touch ID or Enter Password" : "Enter Password"
            color: Qt.rgba(1, 1, 1, 0.6)
            font.family: root.textFont
            font.pixelSize: 13
            font.weight: Font.Medium
            opacity: root.context.password.length === 0 ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: 180 }
            }
        }

        // The dots. Each of the 18 slots is always present; a slot "shows" while the password is
        // long enough. A new dot pops in with a soft spring, a removed one shrinks away, and the
        // others glide to re-centre the row, like the macOS login field.
        Item {
            id: dots
            anchors.fill: parent

            Repeater {
                model: 18

                delegate: Rectangle {
                    id: dot

                    required property int index

                    readonly property bool shown: index < Math.min(root.context.password.length, 18)
                    readonly property int count: Math.max(1, root.layoutCount)
                    readonly property real step: count > 1 ? Math.min(17, (field.width - 56) / (count - 1)) : 17
                    property real p: shown ? 1 : 0

                    width: 9
                    height: 9
                    radius: 4.5
                    color: "#ffffff"
                    y: (field.height - height) / 2
                    x: field.width / 2 + (index - (count - 1) / 2) * step - width / 2
                    scale: p
                    opacity: Math.max(0, Math.min(1, p * 1.8))
                    visible: p > 0.01
                    antialiasing: true

                    // a fresh dot starts at p = 0, so its position snaps; once it is
                    // visible, any later re-centring is animated
                    Behavior on x {
                        enabled: dot.p > 0.05
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on p {
                        NumberAnimation {
                            duration: dot.shown ? 340 : 180
                            easing.type: dot.shown ? Easing.OutBack : Easing.OutCubic
                            easing.overshoot: 2.0
                        }
                    }
                }
            }

            SequentialAnimation on opacity {
                running: root.context.verifying
                loops: Animation.Infinite
                NumberAnimation { to: 0.4; duration: 450; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 450; easing.type: Easing.InOutSine }
                onRunningChanged: {
                    if (!running)
                        dots.opacity = 1;
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: field.y + field.height + 18
        text: root.context.errorText
        color: "#ff9a92"
        font.family: root.textFont
        font.pixelSize: 13
        font.weight: Font.Medium
        opacity: root.errorShown ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
    }

    // ================= animations =================
    // Lock: the wallpaper settles out of a blur, the island springs out of a dot, the clock
    // eases in, and the padlock clicks shut.
    ParallelAnimation {
        id: lockInAnim

        NumberAnimation {
            target: root
            property: "enter"
            from: 0
            to: 1
            duration: 900
            easing.type: Easing.OutCubic
        }
        SequentialAnimation {
            PauseAnimation {
                duration: 160
            }
            NumberAnimation {
                target: root
                property: "island"
                from: 0
                to: 1
                duration: 640
                easing.type: Easing.OutBack
                easing.overshoot: 1.9
            }
        }
        SequentialAnimation {
            PauseAnimation {
                duration: 640
            }
            NumberAnimation {
                target: root
                property: "open"
                to: 0
                duration: 240
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: root
                property: "squish"
                to: 1
                duration: 70
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "squish"
                to: 0
                duration: 320
                easing.type: Easing.OutBack
                easing.overshoot: 2.4
            }
        }
    }

    // Unlock: the shackle pops open, the island stretches with a spring and says "Unlocked",
    // then the clock dissolves and the wallpaper brightens. LockScreen releases the session
    // afterwards.
    ParallelAnimation {
        id: unlockAnim

        NumberAnimation {
            target: root
            property: "open"
            to: 1
            duration: 560
            easing.type: Easing.OutBack
            easing.overshoot: 2.2
        }
        NumberAnimation {
            target: root
            property: "expand"
            to: 1
            duration: 620
            easing.type: Easing.OutBack
            easing.overshoot: 1.5
        }
        SequentialAnimation {
            PauseAnimation {
                duration: 380
            }
            NumberAnimation {
                target: root
                property: "leave"
                to: 1
                duration: 700
                easing.type: Easing.InOutCubic
            }
        }
    }

    // wrong password / unknown finger: the island shakes and the padlock flashes red
    ParallelAnimation {
        id: failAnim

        SequentialAnimation {
            NumberAnimation { target: root; property: "pillShake"; to: 9; duration: 55 }
            NumberAnimation { target: root; property: "pillShake"; to: -9; duration: 80 }
            NumberAnimation { target: root; property: "pillShake"; to: 6; duration: 70 }
            NumberAnimation { target: root; property: "pillShake"; to: -4; duration: 60 }
            NumberAnimation { target: root; property: "pillShake"; to: 0; duration: 50 }
        }
        SequentialAnimation {
            NumberAnimation { target: root; property: "failTint"; to: 1; duration: 90 }
            NumberAnimation { target: root; property: "failTint"; to: 0; duration: 700; easing.type: Easing.OutCubic }
        }
    }

    SequentialAnimation {
        id: fieldShakeAnim

        NumberAnimation { target: root; property: "fieldShake"; to: 12; duration: 55 }
        NumberAnimation { target: root; property: "fieldShake"; to: -12; duration: 80 }
        NumberAnimation { target: root; property: "fieldShake"; to: 8; duration: 70 }
        NumberAnimation { target: root; property: "fieldShake"; to: -5; duration: 60 }
        NumberAnimation { target: root; property: "fieldShake"; to: 0; duration: 50 }
    }

    Component.onCompleted: {
        root.forceActiveFocus();
        lockInAnim.start();
    }
}
