import QtQuick
import "../theme"

// Timer panel: Standard countdown presets + Pomodoro sessions (see the Notchy reference screenshots).
// State and the 1 s tick are owned by DynamicIslandWindow so a running timer survives closing the panel.
Item {
    id: root

    property string iconFontFamily: ""
    property string textFontFamily: ""
    property bool showCondition: false

    property int pomodoroTotal: 25 * 60
    property int pomodoroRemaining: 25 * 60
    property bool pomodoroRunning: false
    property string pomodoroMode: "focus"   // "focus" | "short" (break) | "standard"
    property int sessionsCompleted: 0

    property int statsToday: 0
    property int statsStreak: 0
    property int statsTotal: 0

    signal requestSetRunning(bool running)
    signal requestSetMode(string mode, int total)
    signal requestReset

    readonly property color focusColor: TideTheme.orange
    readonly property color breakColor: TideTheme.green
    readonly property color standardColor: TideTheme.blue
    readonly property color accent: pomodoroMode === "focus" ? focusColor : pomodoroMode === "short" ? breakColor : standardColor

    readonly property bool sessionActive: pomodoroRunning || pomodoroRemaining < pomodoroTotal
    readonly property real progress: 1.0 - pomodoroRemaining / Math.max(1, pomodoroTotal)

    property string tab: "standard"
    property int customMinutes: 15
    readonly property var presets: [1, 2, 3, 5, 10, 25]

    anchors.fill: parent
    opacity: showCondition ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: 200
            easing.type: Easing.InOutQuad
        }
    }

    function syncTab() {
        tab = pomodoroMode === "standard" ? "standard" : "pomodoro";
    }

    onShowConditionChanged: {
        if (showCondition && sessionActive)
            syncTab();
    }
    Component.onCompleted: {
        if (sessionActive)
            syncTab();
    }

    function startSession(mode, secs) {
        root.requestSetMode(mode, secs);
        root.requestSetRunning(true);
    }

    function formatTime(secs) {
        const h = Math.floor(secs / 3600);
        const m = Math.floor((secs % 3600) / 60);
        const s = secs % 60;
        const mm = (h > 0 && m < 10 ? "0" : "") + m;
        return (h > 0 ? h + ":" : "") + mm + ":" + (s < 10 ? "0" : "") + s;
    }

    readonly property string modeLabel: pomodoroMode === "focus" ? "Focus" : pomodoroMode === "short" ? "Break" : "Timer"

    // ── segmented control: Standard | Pomodoro ───────────────────
    Rectangle {
        id: segmented
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        width: 180
        height: 30
        radius: 15
        color: TideTheme.fgA(0.08)
        border.width: 1
        border.color: TideTheme.fgA(0.08)
        opacity: root.sessionActive ? 0 : 1
        visible: opacity > 0.01
        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }

        Rectangle {
            x: 2 + (root.tab === "standard" ? 0 : 88)
            y: 2
            width: 88
            height: 26
            radius: 13
            color: "#f2f2f2"
            Behavior on x {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }
        }

        Row {
            x: 2
            y: 2
            Repeater {
                model: [
                    {
                        key: "standard",
                        label: "Standard"
                    },
                    {
                        key: "pomodoro",
                        label: "Pomodoro"
                    }
                ]
                delegate: Item {
                    width: 88
                    height: 26
                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        font.family: root.textFontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: root.tab === modelData.key ? TideTheme.pill : TideTheme.fgA(0.65)
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.tab = modelData.key
                    }
                }
            }
        }
    }

    // ── Standard: "Set a Timer" ──────────────────────────────────
    Item {
        id: standardView
        anchors.fill: parent
        visible: !root.sessionActive && root.tab === "standard"

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 58
            spacing: 3

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Set a Timer"
                color: TideTheme.fg
                font.family: root.textFontFamily
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Pick a duration to start a countdown"
                color: TideTheme.fgA(0.4)
                font.family: root.textFontFamily
                font.pixelSize: 11
            }
        }

        Row {
            id: presetRow
            anchors.horizontalCenter: parent.horizontalCenter
            y: 106
            spacing: 14

            Repeater {
                model: root.presets
                delegate: Rectangle {
                    width: 56
                    height: 56
                    radius: 28
                    color: presetArea.pressed ? TideTheme.fgA(0.20) : presetArea.containsMouse ? TideTheme.fgA(0.14) : TideTheme.fgA(0.09)
                    scale: presetArea.pressed ? 0.94 : 1.0
                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 100
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: -1
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData
                            color: TideTheme.fg
                            font.family: root.textFontFamily
                            font.pixelSize: 19
                            font.weight: Font.Bold
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "min"
                            color: TideTheme.fgA(0.45)
                            font.family: root.textFontFamily
                            font.pixelSize: 9
                        }
                    }

                    MouseArea {
                        id: presetArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.startSession("standard", modelData * 60)
                    }
                }
            }
        }

        // custom duration: [-]  Custom · 15 minutes  [+]  (click the label to start)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 178
            width: 230
            height: 28
            radius: 14
            color: customArea.containsMouse ? TideTheme.fgA(0.12) : TideTheme.fgA(0.07)
            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }

            Item {
                id: minusBtn
                x: 4
                y: 2
                width: 24
                height: 24
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: minusArea.pressed ? TideTheme.fgA(0.18) : TideTheme.fgA(0.06)
                }
                Text {
                    anchors.centerIn: parent
                    text: "\u2212"
                    color: TideTheme.fg
                    font.pixelSize: 14
                    font.family: root.textFontFamily
                }
                MouseArea {
                    id: minusArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.customMinutes = Math.max(1, root.customMinutes - (root.customMinutes > 30 ? 5 : root.customMinutes > 10 ? 5 : 1))
                }
            }

            Text {
                anchors.centerIn: parent
                text: "Custom \u00b7 " + root.customMinutes + (root.customMinutes === 1 ? " minute" : " minutes")
                color: TideTheme.fgA(0.75)
                font.family: root.textFontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
            }

            MouseArea {
                id: customArea
                anchors.left: minusBtn.right
                anchors.right: plusBtn.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.startSession("standard", root.customMinutes * 60)
            }

            Item {
                id: plusBtn
                x: parent.width - 28
                y: 2
                width: 24
                height: 24
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: plusArea.pressed ? TideTheme.fgA(0.18) : TideTheme.fgA(0.06)
                }
                Text {
                    anchors.centerIn: parent
                    text: "+"
                    color: TideTheme.fg
                    font.pixelSize: 14
                    font.family: root.textFontFamily
                }
                MouseArea {
                    id: plusArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.customMinutes = Math.min(180, root.customMinutes + (root.customMinutes >= 10 ? 5 : 1))
                }
            }
        }
    }

    // ── Pomodoro: "Stay in flow" ─────────────────────────────────
    Item {
        id: pomodoroView
        anchors.horizontalCenter: parent.horizontalCenter
        width: 440
        height: parent.height
        visible: !root.sessionActive && root.tab === "pomodoro"

        Rectangle {
            id: headTile
            x: 0
            y: 54
            width: 52
            height: 52
            radius: 14
            color: Qt.rgba(root.focusColor.r, root.focusColor.g, root.focusColor.b, 0.12)
            border.width: 1
            border.color: Qt.rgba(root.focusColor.r, root.focusColor.g, root.focusColor.b, 0.18)
            Text {
                anchors.centerIn: parent
                text: "\uf017"
                font.family: root.iconFontFamily
                font.pixelSize: 22
                color: root.focusColor
            }
        }

        Column {
            anchors.left: headTile.right
            anchors.leftMargin: 12
            anchors.verticalCenter: headTile.verticalCenter
            spacing: 1
            Text {
                text: "POMODORO"
                color: TideTheme.fgA(0.4)
                font.family: root.textFontFamily
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }
            Text {
                text: "Stay in flow"
                color: TideTheme.fg
                font.family: root.textFontFamily
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                text: "Pick a session \u2014 focus, then a short break."
                color: TideTheme.fgA(0.4)
                font.family: root.textFontFamily
                font.pixelSize: 11
            }
        }

        Column {
            x: 0
            y: 114
            width: parent.width
            spacing: 6

            Repeater {
                model: [
                    {
                        mode: "focus",
                        title: "Focus",
                        sub: "Deep work",
                        mins: 25,
                        icon: "\uf017",
                        col: TideTheme.orange
                    },
                    {
                        mode: "short",
                        title: "Break",
                        sub: "Step away",
                        mins: 5,
                        icon: "\uf0f4",
                        col: TideTheme.green
                    }
                ]
                delegate: Rectangle {
                    width: 440
                    height: 40
                    radius: 12
                    color: rowArea.pressed ? TideTheme.fgA(0.12) : rowArea.containsMouse ? TideTheme.fgA(0.09) : TideTheme.fgA(0.055)
                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }

                    Rectangle {
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26
                        radius: 13
                        color: Qt.rgba(Qt.color(modelData.col).r, Qt.color(modelData.col).g, Qt.color(modelData.col).b, 0.14)
                        border.width: 1
                        border.color: Qt.rgba(Qt.color(modelData.col).r, Qt.color(modelData.col).g, Qt.color(modelData.col).b, 0.5)
                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            font.family: root.iconFontFamily
                            font.pixelSize: 11
                            color: modelData.col
                        }
                    }

                    Column {
                        x: 44
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: modelData.title
                            color: TideTheme.fg
                            font.family: root.textFontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: modelData.sub
                            color: TideTheme.fgA(0.38)
                            font.family: root.textFontFamily
                            font.pixelSize: 10
                        }
                    }

                    Text {
                        anchors.right: chevron.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.mins + " min"
                        color: TideTheme.fgA(0.55)
                        font.family: root.textFontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                    Text {
                        id: chevron
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\uf054"
                        font.family: root.iconFontFamily
                        font.pixelSize: 9
                        color: TideTheme.fgA(0.3)
                    }

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.startSession(modelData.mode, modelData.mins * 60)
                    }
                }
            }
        }

        Row {
            x: 0
            y: 208
            spacing: 8

            Repeater {
                model: [
                    {
                        value: root.statsToday,
                        label: "today",
                        icon: "\uf058",
                        col: TideTheme.orange
                    },
                    {
                        value: root.statsStreak,
                        label: "streak",
                        icon: "\uf06d",
                        col: TideTheme.orange
                    },
                    {
                        value: root.statsTotal,
                        label: "total",
                        icon: "\uf201",
                        col: TideTheme.orange
                    }
                ]
                delegate: Rectangle {
                    width: (440 - 16) / 3
                    height: 24
                    radius: 12
                    color: TideTheme.fgA(0.055)

                    Row {
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.icon
                            font.family: root.iconFontFamily
                            font.pixelSize: 9
                            color: modelData.col
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.value
                            color: TideTheme.fg
                            font.family: root.textFontFamily
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: TideTheme.fgA(0.4)
                            font.family: root.textFontFamily
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }

    // ── Running / paused session ─────────────────────────────────
    Row {
        id: activeView
        anchors.centerIn: parent
        spacing: 28
        visible: root.sessionActive

        Item {
            width: 130
            height: 130
            anchors.verticalCenter: parent.verticalCenter

            Canvas {
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    ctx.beginPath();
                    ctx.arc(width / 2, height / 2, 56, 0, Math.PI * 2);
                    ctx.strokeStyle = TideTheme.fgA(0.08);
                    ctx.lineWidth = 7;
                    ctx.stroke();
                }
            }

            Canvas {
                id: progressRing
                anchors.fill: parent
                property real prog: root.progress
                property color col: root.accent
                onProgChanged: requestPaint()
                onColChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    if (prog <= 0)
                        return;
                    ctx.beginPath();
                    ctx.arc(width / 2, height / 2, 56, -Math.PI / 2, -Math.PI / 2 + prog * Math.PI * 2);
                    ctx.strokeStyle = col;
                    ctx.lineWidth = 7;
                    ctx.lineCap = "round";
                    ctx.stroke();
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 2
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.formatTime(root.pomodoroRemaining)
                    color: root.pomodoroRunning ? TideTheme.fg : TideTheme.fgA(0.6)
                    font.family: root.textFontFamily
                    font.pixelSize: root.pomodoroRemaining >= 3600 ? 22 : 28
                    font.weight: Font.Light
                    font.letterSpacing: -1
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.pomodoroRunning ? root.modeLabel : "Paused"
                    color: root.accent
                    font.family: root.textFontFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Column {
                spacing: 2
                Text {
                    text: root.pomodoroMode === "focus" ? "Stay in flow" : root.pomodoroMode === "short" ? "Take a breather" : "Countdown"
                    color: TideTheme.fg
                    font.family: root.textFontFamily
                    font.pixelSize: 16
                    font.weight: Font.Bold
                }
                Text {
                    text: Math.round(root.pomodoroTotal / 60) + " min \u00b7 " + Math.round(root.progress * 100) + "% done"
                    color: TideTheme.fgA(0.4)
                    font.family: root.textFontFamily
                    font.pixelSize: 11
                }
            }

            Row {
                spacing: 8

                Rectangle {
                    width: 96
                    height: 30
                    radius: 15
                    color: root.pomodoroRunning ? TideTheme.fgA(0.12) : root.accent
                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }
                    }
                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.pomodoroRunning ? "\uf04c" : "\uf04b"
                            font.family: root.iconFontFamily
                            font.pixelSize: 10
                            color: root.pomodoroRunning ? TideTheme.fg : TideTheme.pill
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.pomodoroRunning ? "Pause" : "Resume"
                            font.family: root.textFontFamily
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: root.pomodoroRunning ? TideTheme.fg : TideTheme.pill
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.requestSetRunning(!root.pomodoroRunning)
                    }
                }

                Rectangle {
                    width: 70
                    height: 30
                    radius: 15
                    color: resetMouse.pressed ? TideTheme.fgA(0.16) : TideTheme.fgA(0.07)
                    Text {
                        anchors.centerIn: parent
                        text: "Reset"
                        color: TideTheme.fgA(0.6)
                        font.family: root.textFontFamily
                        font.pixelSize: 11
                    }
                    MouseArea {
                        id: resetMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.requestReset()
                    }
                }
            }
        }
    }
}
