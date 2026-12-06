import QtQuick
import QtQuick.Effects
import Quickshell
import "../theme"
import "../settings"

// One lock screen per monitor:
//   dimmed wallpaper, one huge liquid-glass clock, a small black Dynamic-Island pill with a padlock.
//   Nothing else is visible until you type: then a glass password field slides in.
FocusScope {
    id: root

    required property var context
    property string screenName: ""

    readonly property var clockFonts: ["SF Pro Rounded", "SF Pro Display", "SF Pro", "Inter"]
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

    // ================= clock: liquid glass =================
    // The same glyph is used as a mask for every layer: a magnified, blurred copy of the wallpaper
    // (the glass body), a lit-from-above sheen with a moving glint, and bright inner rims on the
    // edges that face the light, so the digits read as a thick pane of glass over the picture.
    Item {
        id: glyphMask
        anchors.fill: parent
        visible: false
        layer.enabled: true

        Text {
            anchors.centerIn: parent
            text: root.timeText
            color: "white"
            font.family: root.clockFont
            font.pixelSize: root.clockPx
            font.weight: Font.Black
            font.letterSpacing: root.clockSpacing
        }
    }

    // glyph nudged towards the lower right: "glyph minus this" is the rim facing the light
    Item {
        id: glyphShiftHi
        anchors.fill: parent
        visible: false
        layer.enabled: true

        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: Math.max(2, root.clockPx * 0.011)
            anchors.verticalCenterOffset: Math.max(2.4, root.clockPx * 0.013)
            text: root.timeText
            color: "white"
            font.family: root.clockFont
            font.pixelSize: root.clockPx
            font.weight: Font.Black
            font.letterSpacing: root.clockSpacing
        }
    }

    // glyph nudged towards the upper left: the faint reflected rim on the far side
    Item {
        id: glyphShiftLo
        anchors.fill: parent
        visible: false
        layer.enabled: true

        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -Math.max(1.6, root.clockPx * 0.008)
            anchors.verticalCenterOffset: -Math.max(2, root.clockPx * 0.01)
            text: root.timeText
            color: "white"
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

        ShaderEffectSource {
            anchors.fill: parent
            sourceItem: wall
            scale: 1.045
        }
    }

    // light and glint, drawn once and masked by the glyph
    Item {
        id: sheenSrc
        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            x: 0
            width: parent.width
            y: root.height * 0.5 - root.clockPx * 0.5
            height: root.clockPx
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.38) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.12) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.02) }
            }
        }

        Rectangle {
            width: root.width * 0.14
            height: root.height * 1.5
            y: -root.height * 0.25
            x: -width + (root.width + width * 2) * root.sweep
            rotation: 18
            opacity: Math.sin(root.sweep * Math.PI) * 0.9
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.50) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }
    }

    // glass body
    MultiEffect {
        id: clockGlass
        anchors.fill: parent
        visible: root.wallReady
        source: lens
        maskEnabled: true
        maskSource: glyphMask
        blurEnabled: true
        blur: 0.55
        blurMax: 40
        brightness: 0.30
        contrast: -0.12
        saturation: 1.15
        colorization: 0.34
        colorizationColor: "#f2f2ee"
        shadowEnabled: true
        shadowColor: "black"
        shadowOpacity: 0.42
        shadowBlur: 1.0
        shadowVerticalOffset: Math.round(root.clockPx * 0.045)
        opacity: root.enter * (1 - root.leave) * 0.96
        scale: (1.1 - 0.1 * root.enter) * (1 + 0.1 * root.leave)
    }

    MultiEffect {
        anchors.fill: parent
        visible: root.wallReady
        source: sheenSrc
        maskEnabled: true
        maskSource: glyphMask
        opacity: root.enter * (1 - root.leave)
        scale: clockGlass.scale
    }

    // bright rim on the edges that face the light
    MultiEffect {
        anchors.fill: parent
        visible: root.wallReady
        source: glyphMask
        maskEnabled: true
        maskSource: glyphShiftHi
        maskInverted: true
        colorization: 1.0
        colorizationColor: "white"
        blurEnabled: true
        blur: 0.04
        blurMax: 8
        opacity: root.enter * (1 - root.leave) * 0.85
        scale: clockGlass.scale
    }

    // fainter reflected rim on the opposite edges
    MultiEffect {
        anchors.fill: parent
        visible: root.wallReady
        source: glyphMask
        maskEnabled: true
        maskSource: glyphShiftLo
        maskInverted: true
        colorization: 1.0
        colorizationColor: "white"
        blurEnabled: true
        blur: 0.04
        blurMax: 8
        opacity: root.enter * (1 - root.leave) * 0.28
        scale: clockGlass.scale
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

        // grows out of a dot, overshoots, settles; then stretches for "Unlocked"
        width: 16 + 54 * root.island + 56 * root.expand
        height: 16 + 20 * Math.min(root.island, 1.0) + 2 * Math.max(0, root.island - 1) + 4 * root.expand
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

            Item {
                id: lockIcon
                width: 17
                height: 24
                anchors.verticalCenter: parent.verticalCenter
                scale: (0.82 + 0.18 * pill.iconShow) * (1 - 0.11 * root.squish)

                // drawn at 2x and scaled down so the strokes stay crisp
                Canvas {
                    id: lockCanvas
                    width: 40
                    height: 56
                    scale: 0.425
                    transformOrigin: Item.TopLeft

                    property real o: root.open
                    property color col: pill.lockColor
                    onOChanged: requestPaint()
                    onColChanged: requestPaint()
                    onWidthChanged: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.setTransform(1, 0, 0, 1, 0, 0);
                        ctx.clearRect(0, 0, width, height);
                        ctx.scale(2, 2);
                        ctx.translate(2, 5);
                        ctx.lineWidth = 2.2;
                        ctx.lineCap = "round";
                        ctx.lineJoin = "round";
                        ctx.strokeStyle = col;
                        ctx.fillStyle = col;

                        // shackle: when open it lifts, the left leg comes free and it swings
                        ctx.save();
                        ctx.translate(12.4, 9.5);
                        ctx.rotate(o * 12 * Math.PI / 180);
                        ctx.translate(-12.4, -9.5);
                        const ya = 5.2 - 2.8 * o;
                        ctx.beginPath();
                        ctx.moveTo(3.6, 9.5 - 5.0 * o);
                        ctx.lineTo(3.6, ya);
                        ctx.arc(8, ya, 4.4, Math.PI, 2 * Math.PI, false);
                        ctx.lineTo(12.4, 9.5);
                        ctx.stroke();
                        ctx.restore();

                        // body
                        ctx.beginPath();
                        ctx.roundedRect(0, 8.5, 16, 11.5, 3.4, 3.4);
                        ctx.fill();
                    }
                }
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

    // ================= password field (only while typing): liquid glass =================
    Item {
        id: field
        width: 300
        height: 52
        x: (root.width - width) / 2 + root.fieldShake
        y: Math.round(root.height * 0.5 + root.height * 0.14 + 70) + (1 - root.fieldProg) * 16
        opacity: root.fieldProg * (1 - root.leave)
        scale: 0.9 + 0.1 * root.fieldProg
        visible: opacity > 0.01

        // the wallpaper directly behind the field, so the glass blurs what is really there
        ShaderEffectSource {
            id: fieldSnap
            width: field.width
            height: field.height
            visible: false
            sourceItem: wall
            sourceRect: Qt.rect(field.x, field.y, field.width, field.height)
        }

        Rectangle {
            id: fieldMask
            anchors.fill: parent
            radius: height / 2
            visible: false
            layer.enabled: true
        }

        Rectangle {
            id: fieldInset
            anchors.fill: parent
            anchors.margins: 1.2
            radius: height / 2
            visible: false
            layer.enabled: true
        }

        Rectangle {
            id: fieldRimSrc
            anchors.fill: parent
            radius: height / 2
            visible: false
            layer.enabled: true
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.75) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.16) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.34) }
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: fieldSnap
            maskEnabled: true
            maskSource: fieldMask
            blurEnabled: true
            blur: 0.8
            blurMax: 40
            brightness: 0.16
            saturation: 1.2
            colorization: 0.2
            colorizationColor: "#ffffff"
        }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.20) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.07) }
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: fieldRimSrc
            maskEnabled: true
            maskSource: fieldInset
            maskInverted: true
        }

        Row {
            id: dots
            anchors.centerIn: parent
            spacing: 9

            Repeater {
                model: Math.min(root.context.password.length, 18)

                delegate: Rectangle {
                    width: 10
                    height: 10
                    radius: 5
                    color: "white"
                    opacity: 0.96
                    scale: 0

                    Component.onCompleted: scale = 1
                    Behavior on scale {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutBack
                        }
                    }
                }
            }

            SequentialAnimation on opacity {
                running: root.context.verifying
                loops: Animation.Infinite
                NumberAnimation {
                    to: 0.4
                    duration: 450
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 1
                    duration: 450
                    easing.type: Easing.InOutSine
                }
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
