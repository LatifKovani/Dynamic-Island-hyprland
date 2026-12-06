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
    // an occasional glint across the glass keeps the clock feeling alive
    Timer {
        interval: 14000
        repeat: true
        running: root.enter >= 1 && root.leave === 0
        onTriggered: glintAnim.restart()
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

    // ================= clock: frosted glass =================
    // Flat on purpose: the glyph masks a blurred, light-grey tinted copy of the wallpaper, so the
    // picture's colours bleed through softly. No edges, shadow or sheen, so nothing looks 3D.
    Item {
        id: glyphMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4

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

    // base: the digits themselves in a flat frosted grey (crisp, smooth edges)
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
        opacity: root.enter * (1 - root.leave) * 0.86
        scale: clockGlass.scale
    }

    // wallpaper colours softly blurred and brightened inside the digits (pastel bleed-through)
    MultiEffect {
        id: clockGlass
        anchors.fill: parent
        visible: root.wallReady
        source: lens
        maskEnabled: true
        maskSource: glyphMask
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        brightness: 0.38
        contrast: -0.1
        saturation: 1.5
        opacity: root.enter * (1 - root.leave) * 0.55
        scale: (1.1 - 0.1 * root.enter) * (1 + 0.1 * root.leave)
    }

    // plain fallback when there is no wallpaper to sample
    Text {
        visible: !root.wallReady
        anchors.centerIn: parent
        text: root.timeText
        color: "#d8d8d2"
        font.family: root.clockFont
        font.pixelSize: root.clockPx
        font.weight: Font.Black
        font.letterSpacing: root.clockSpacing
        opacity: root.enter * (1 - root.leave) * 0.9
        scale: (1.1 - 0.1 * root.enter) * (1 + 0.1 * root.leave)
    }

    // ================= Dynamic Island pill =================
    Rectangle {
        id: pill
        readonly property color lockColor: Qt.tint(Qt.tint("#ffffff", Qt.rgba(TideTheme.green.r, TideTheme.green.g, TideTheme.green.b, root.expand * 0.9)), Qt.rgba(TideTheme.red.r, TideTheme.red.g, TideTheme.red.b, root.failTint * 0.9))
        readonly property real iconShow: Math.max(0, Math.min(1, (root.island - 0.45) * 2.2))

        // grows out of a dot, overshoots, settles (88 x 34); then stretches for "Unlocked" (~150 wide)
        width: 22 + 66 * root.island + 62 * root.expand
        height: 16 + 18 * Math.min(root.island, 1.0) + 2 * Math.max(0, root.island - 1) + 3 * root.expand
        x: (root.width - width) / 2 + root.pillShake
        y: Math.round(root.height * 0.043) - 10 * root.leave
        radius: height / 2
        color: "black"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.07)
        opacity: root.enter * (1 - root.leave * 0.9)

        // faint light on the upper edge, like the real island's glass cover
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }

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
                color: "white"
                font.family: root.textFont
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }
    }

    // ================= password field (only while typing): macOS-style pill =================
    property real bump: 0

    Connections {
        target: root.context
        function onPasswordChanged() {
            bumpAnim.restart();
        }
    }

    SequentialAnimation {
        id: bumpAnim
        NumberAnimation { target: root; property: "bump"; to: 1; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "bump"; to: 0; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 3 }
    }

    Item {
        id: field
        width: 240
        height: 38
        x: (root.width - width) / 2 + root.fieldShake
        y: Math.round(root.height * 0.5 + root.height * 0.14 + 70) + (1 - root.fieldProg) * 16
        opacity: root.fieldProg * (1 - root.leave)
        scale: (0.94 + 0.06 * root.fieldProg) * (1 + 0.025 * root.bump)
        visible: opacity > 0.01

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.16 + 0.05 * root.bump)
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
                NumberAnimation { duration: 160 }
            }
        }

        Row {
            id: dots
            anchors.centerIn: parent
            spacing: 8

            Repeater {
                model: Math.min(root.context.password.length, 18)

                delegate: Rectangle {
                    width: 9
                    height: 9
                    radius: 4.5
                    color: "#ffffff"
                    scale: 0
                    opacity: 0

                    Component.onCompleted: {
                        scale = 1;
                        opacity = 1;
                    }
                    Behavior on scale {
                        NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2.6 }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: 140 }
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
    // eases in with a glint, and the padlock clicks shut.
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
        SequentialAnimation {
            PauseAnimation {
                duration: 520
            }
            NumberAnimation {
                target: root
                property: "sweep"
                from: 0
                to: 1
                duration: 1500
                easing.type: Easing.InOutSine
            }
        }
    }

    SequentialAnimation {
        id: glintAnim

        NumberAnimation {
            target: root
            property: "sweep"
            from: 0
            to: 1
            duration: 1600
            easing.type: Easing.InOutSine
        }
    }

    // Unlock: the shackle pops open and swings, the island stretches with a spring and says
    // "Unlocked", then the clock dissolves and the wallpaper brightens. LockScreen releases the
    // session afterwards.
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
