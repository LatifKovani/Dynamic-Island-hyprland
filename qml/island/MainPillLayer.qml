import QtQuick
import "../theme"
import QtQuick.LocalStorage
import Quickshell.Widgets
import Quickshell.Services.Mpris
import IslandBackend

// Hover state of the main pill (720 x 220), 20 px left padding, 12 px right padding, three columns:
//   left   (x 20)  - system analytics (CPU / Memory / Storage), stacked vertically
//   middle (x 188) - clock, day strip, compact media player under the calendar
//   right  (x 496) - battery + timer + todo + lock, then the "Up Next" todo list
Item {
    id: root

    property bool showCondition: false
    property string timeText: ""
    property int visibleDays: 5
    property string iconFontFamily: ""
    property string textFontFamily: ""
    property string heroFontFamily: ""

    property var activePlayer: null
    property string artSource: ""
    property string currentTrack: ""
    property string currentArtist: ""
    property real trackProgress: 0
    property string timePlayed: "0:00"
    property string timeTotal: "0:00"

    property int batteryCapacity: 0
    property bool isCharging: false

    // month is 0-based, like Date
    signal dayClicked(int year, int month, int day)
    signal timerRequested
    signal todoRequested
    signal lockRequested

    readonly property bool isPlaying: activePlayer && activePlayer.playbackState === MprisPlaybackState.Playing
    readonly property var todoAccents: ["#c24bff", "#30d158", "#0a84ff", "#ff9f0a", "#ff453a"]
    property real dragProgress: 0

    anchors.fill: parent
    opacity: showCondition ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: root.showCondition ? 300 : 150
            easing.type: Easing.InOutQuad
        }
    }

    // ---- media helpers (same behaviour as PlayerCardLayer) ----
    readonly property real trackLength: {
        const p = activePlayer;
        if (!p)
            return 0;
        const l = Number(p.length) || 0;
        if (l > 0)
            return l;
        const m = p.metadata ? Number(p.metadata["mpris:length"]) : 0;
        return m > 0 ? m / 1000000 : 0;
    }

    function formatSeconds(value) {
        const s = Math.max(0, Math.floor(Number(value) || 0));
        return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60);
    }

    function seekToFraction(f) {
        const p = activePlayer;
        if (!p || trackLength <= 0 || !p.canSeek)
            return;
        const target = Math.max(0, Math.min(trackLength, f * trackLength));
        if (p.positionSupported)
            p.position = target;
        else
            p.seek(target - p.position);
    }

    function togglePlayback() {
        if (!activePlayer || !activePlayer.canControl)
            return;
        if (activePlayer.canTogglePlaying) {
            activePlayer.togglePlaying();
            return;
        }
        if (activePlayer.playbackState === MprisPlaybackState.Playing) {
            if (activePlayer.canPause)
                activePlayer.pause();
            return;
        }
        if (activePlayer.canPlay)
            activePlayer.play();
    }

    function goPrevious() {
        const p = activePlayer;
        if (!p)
            return;
        if (p.canGoPrevious)
            p.previous();
        else if (p.canSeek && p.positionSupported)
            p.position = 0;
        else if (p.canSeek)
            p.seek(-p.position);
    }

    // ---- todo (reads the same database as Todo.qml; only open items, text only) ----
    ListModel {
        id: todoModel
    }

    property var todoDatabase: null

    function todoDb() {
        if (!todoDatabase) {
            todoDatabase = LocalStorage.openDatabaseSync("QuickshellTodo", "1.0", "Todo list", 500000);
            todoDatabase.transaction(function (tx) {
                tx.executeSql("CREATE TABLE IF NOT EXISTS todos (id INTEGER PRIMARY KEY AUTOINCREMENT, text TEXT, done INTEGER DEFAULT 0)");
            });
        }
        return todoDatabase;
    }

    function loadTodos() {
        todoModel.clear();
        try {
            todoDb().transaction(function (tx) {
                const rs = tx.executeSql("SELECT text FROM todos WHERE done = 0 ORDER BY id");
                for (let i = 0; i < rs.rows.length; i++)
                    todoModel.append({
                        itemText: rs.rows.item(i).text
                    });
            });
        } catch (e) {
            console.log("[MainPillLayer] could not read todos:", e);
        }
    }

    Component.onCompleted: loadTodos()
    onShowConditionChanged: {
        if (showCondition)
            loadTodos();
    }

    // ================= left column: system analytics =================
    Item {
        x: 20
        y: 20
        width: 140
        height: 180

        SystemAnalytics {
            x: 0
            y: 0
            active: root.showCondition
            iconFontFamily: root.iconFontFamily
            textFontFamily: root.textFontFamily
        }
    }

    // ================= middle: clock + day strip + media player =================
    // clock centre sits on y = 36 (same centre line as the battery row), strip top on y = 58,
    // media player top on y = 124
    Item {
        x: 188
        y: 0
        width: 280
        height: 220

        ClockCalendarLayer {
            timeText: root.timeText
            heroFontFamily: root.heroFontFamily
            textFontFamily: root.textFontFamily
            showCondition: root.showCondition
            visibleDays: root.visibleDays
            accentColor: TideTheme.accent
            clockCenterY: 36
            stripBottomMargin: 118
            onDayClicked: (year, month, day) => root.dayClicked(year, month, day)
        }

        // ---- media player (art, title + artist, progress with times, small controls) ----
        Item {
            x: 0
            y: 124
            width: 280
            height: 52

            ClippingRectangle {
                x: 0
                y: 4
                width: 44
                height: 44
                radius: 10
                color: "#2a2a2a"

                Image {
                    id: artImage
                    anchors.fill: parent
                    source: root.activePlayer ? root.artSource : ""
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    asynchronous: true
                    cache: true
                }

                Text {
                    anchors.centerIn: parent
                    visible: artImage.status !== Image.Ready
                    text: "\uf001"
                    font.family: root.iconFontFamily
                    font.pixelSize: 16
                    color: TideTheme.fg
                    opacity: 0.5
                }
            }

            Text {
                id: trackTitle
                x: 56
                y: 4
                width: Math.min(implicitWidth, 84)
                height: 18
                text: root.activePlayer && root.currentTrack !== "" ? root.currentTrack : "Not playing"
                color: root.activePlayer ? TideTheme.fg : TideTheme.fgA(0.5)
                font.family: root.textFontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                anchors.left: trackTitle.right
                anchors.leftMargin: 6
                y: 4
                width: Math.max(0, 126 - trackTitle.width)
                height: 18
                visible: root.activePlayer && root.currentArtist !== ""
                text: root.currentArtist
                color: TideTheme.fgA(0.5)
                font.family: root.textFontFamily
                font.pixelSize: 12
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            // progress row
            Text {
                x: 56
                y: 28
                width: 26
                height: 14
                visible: !!root.activePlayer
                text: seekArea.pressed ? root.formatSeconds(root.dragProgress * root.trackLength) : root.timePlayed
                color: TideTheme.fgA(0.45)
                font.family: root.textFontFamily
                font.pixelSize: 10
                verticalAlignment: Text.AlignVCenter
            }

            Rectangle {
                x: 86
                y: 33
                width: 74
                height: 3
                radius: 1.5
                color: TideTheme.fgA(0.16)
                opacity: root.activePlayer ? 1 : 0.5

                Rectangle {
                    x: 0
                    y: 0
                    width: 74 * Math.max(0, Math.min(1, seekArea.pressed ? root.dragProgress : root.trackProgress))
                    height: 3
                    radius: 1.5
                    color: TideTheme.fg
                }
            }

            Text {
                x: 164
                y: 28
                width: 26
                height: 14
                visible: !!root.activePlayer
                text: root.timeTotal
                color: TideTheme.fgA(0.45)
                font.family: root.textFontFamily
                font.pixelSize: 10
                verticalAlignment: Text.AlignVCenter
            }

            MouseArea {
                id: seekArea
                x: 86
                y: 25
                width: 74
                height: 19
                enabled: !!root.activePlayer
                cursorShape: Qt.PointingHandCursor
                onPressed: m => root.dragProgress = Math.max(0, Math.min(1, m.x / width))
                onPositionChanged: m => {
                    if (pressed)
                        root.dragProgress = Math.max(0, Math.min(1, m.x / width));
                }
                onReleased: root.seekToFraction(root.dragProgress)
            }

            // controls
            Row {
                x: 196
                y: 14
                width: 84
                height: 24
                spacing: 6

                Item {
                    width: 24
                    height: 24
                    opacity: prevButtonArea.enabled ? 1 : 0.3
                    scale: prevButtonArea.pressed ? 0.88 : 1.0

                    Text {
                        anchors.centerIn: parent
                        text: "\uf048"
                        color: prevButtonArea.containsMouse ? TideTheme.fg : TideTheme.fgA(0.85)
                        font.family: root.iconFontFamily
                        font.pixelSize: 13
                    }

                    MouseArea {
                        id: prevButtonArea
                        anchors.fill: parent
                        enabled: !!root.activePlayer && (root.activePlayer.canGoPrevious || root.activePlayer.canSeek)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goPrevious()
                    }
                }

                Item {
                    width: 24
                    height: 24
                    opacity: playButtonArea.enabled ? 1 : 0.3
                    scale: playButtonArea.pressed ? 0.88 : 1.0

                    Text {
                        anchors.centerIn: parent
                        text: root.isPlaying ? "\uf04c" : "\uf04b"
                        color: playButtonArea.containsMouse ? TideTheme.fg : TideTheme.fgA(0.85)
                        font.family: root.iconFontFamily
                        font.pixelSize: 13
                    }

                    MouseArea {
                        id: playButtonArea
                        anchors.fill: parent
                        enabled: !!root.activePlayer
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.togglePlayback()
                    }
                }

                Item {
                    width: 24
                    height: 24
                    opacity: nextButtonArea.enabled ? 1 : 0.3
                    scale: nextButtonArea.pressed ? 0.88 : 1.0

                    Text {
                        anchors.centerIn: parent
                        text: "\uf051"
                        color: nextButtonArea.containsMouse ? TideTheme.fg : TideTheme.fgA(0.85)
                        font.family: root.iconFontFamily
                        font.pixelSize: 13
                    }

                    MouseArea {
                        id: nextButtonArea
                        anchors.fill: parent
                        enabled: !!root.activePlayer && root.activePlayer.canGoNext
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.activePlayer && root.activePlayer.canGoNext)
                                root.activePlayer.next();
                        }
                    }
                }
            }
        }
    }

    // ================= right column =================
    Item {
        x: 496
        y: 20
        width: 212
        height: 180

        // ---- battery (same look as the control center header) ----
        Item {
            id: pillBattery
            x: 0
            y: 8
            width: 80
            height: 17
            visible: root.batteryCapacity >= 0

            readonly property int bw: 34
            readonly property int bh: 16
            readonly property int r: 5
            readonly property real level: Math.max(0, Math.min(100, root.batteryCapacity))
            readonly property color chargingGreen: "#5fc466"
            readonly property color fillColor: root.isCharging ? chargingGreen : (root.batteryCapacity <= 20 ? TideTheme.red : TideTheme.fg)
            readonly property color emptyColor: TideTheme.fgA(0.35)

            Text {
                id: pillBatteryText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 38
                horizontalAlignment: Text.AlignRight
                text: root.batteryCapacity + " %"
                color: TideTheme.fg
                font.pixelSize: 15
                font.family: root.textFontFamily
                font.weight: Font.Medium
            }

            Item {
                anchors.left: pillBatteryText.right
                anchors.leftMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                width: pillBattery.bw + 3
                height: pillBattery.bh

                ClippingRectangle {
                    id: pillBatteryBody
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: pillBattery.bw
                    height: pillBattery.bh
                    radius: pillBattery.r
                    color: pillBattery.emptyColor
                    antialiasing: true

                    Rectangle {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        width: parent.width * (pillBattery.level / 100.0)
                        radius: 0
                        color: pillBattery.fillColor

                        Behavior on width {
                            NumberAnimation {
                                duration: 300
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on color {
                            ColorAnimation {
                                duration: 300
                            }
                        }
                    }

                    Item {
                        id: pillBolt
                        visible: root.isCharging
                        anchors.centerIn: parent
                        width: 14
                        height: 14

                        readonly property real outline: 1.6
                        readonly property var offsets: [[-1, 0], [1, 0], [0, -1], [0, 1], [-0.7, -0.7], [0.7, -0.7], [-0.7, 0.7], [0.7, 0.7]]

                        Repeater {
                            model: pillBolt.offsets

                            delegate: Text {
                                required property var modelData
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: modelData[0] * pillBolt.outline
                                anchors.verticalCenterOffset: modelData[1] * pillBolt.outline
                                text: "\uf0e7"
                                color: "#1c1c1e"
                                font.pixelSize: 13
                                font.family: root.iconFontFamily
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "\uf0e7"
                            color: "white"
                            font.pixelSize: 13
                            font.family: root.iconFontFamily
                        }
                    }
                }

                Rectangle {
                    width: 2
                    height: 5
                    radius: 1
                    anchors.left: pillBatteryBody.right
                    anchors.leftMargin: 1
                    anchors.verticalCenter: parent.verticalCenter
                    color: pillBattery.level >= 100 ? pillBattery.fillColor : pillBattery.emptyColor
                    Behavior on color {
                        ColorAnimation {
                            duration: 300
                        }
                    }
                }
            }
        }

        Rectangle {
            x: 92
            y: 0
            width: 32
            height: 32
            radius: 16
            color: timerArea.containsMouse ? TideTheme.fgA(0.20) : TideTheme.fgA(0.10)
            scale: timerArea.pressed ? 0.92 : 1.0

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }

            Text {
                anchors.centerIn: parent
                text: "\uf017"
                color: TideTheme.fg
                font.family: root.iconFontFamily
                font.pixelSize: 14
            }

            MouseArea {
                id: timerArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.timerRequested()
            }
        }

        Rectangle {
            x: 130
            y: 0
            width: 32
            height: 32
            radius: 16
            color: todoButtonArea.containsMouse ? TideTheme.fgA(0.20) : TideTheme.fgA(0.10)
            scale: todoButtonArea.pressed ? 0.92 : 1.0

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }

            Text {
                anchors.centerIn: parent
                text: "\uf0ae"
                color: TideTheme.fg
                font.family: root.iconFontFamily
                font.pixelSize: 14
            }

            MouseArea {
                id: todoButtonArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.todoRequested()
            }
        }

        Rectangle {
            x: 168
            y: 0
            width: 32
            height: 32
            radius: 16
            color: lockArea.containsMouse ? TideTheme.fgA(0.20) : TideTheme.fgA(0.10)
            scale: lockArea.pressed ? 0.92 : 1.0

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }

            Text {
                anchors.centerIn: parent
                text: "\uf023"
                color: TideTheme.fg
                font.family: root.iconFontFamily
                font.pixelSize: 14
            }

            MouseArea {
                id: lockArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.lockRequested()
            }
        }
        Text {
            x: 0
            y: 42
            width: 212
            height: 16
            text: "UP NEXT"
            color: TideTheme.fgA(0.5)
            font.family: root.textFontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.letterSpacing: 0.8
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            x: 0
            y: 64
            width: 212
            height: 24
            visible: todoModel.count === 0
            text: "Nothing up next"
            color: TideTheme.fgA(0.35)
            font.family: root.textFontFamily
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
        }

        ListView {
            x: 0
            y: 64
            width: 212
            height: 116
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            model: todoModel

            delegate: Item {
                id: todoRow

                required property string itemText
                property int rowIndex: typeof index === "number" ? index : 0

                width: 212
                height: Math.max(24, todoLabel.implicitHeight + 6)

                Rectangle {
                    x: 0
                    y: 3
                    width: 3
                    height: todoRow.height - 6
                    radius: 1.5
                    color: root.todoAccents[todoRow.rowIndex % root.todoAccents.length]
                }

                Text {
                    id: todoLabel
                    x: 14
                    y: 3
                    width: 198
                    text: todoRow.itemText
                    color: todoRowArea.containsMouse ? TideTheme.fg : TideTheme.fgA(0.9)
                    font.family: root.textFontFamily
                    font.pixelSize: 13
                    wrapMode: Text.Wrap
                }

                MouseArea {
                    id: todoRowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.todoRequested()
                }
            }
        }
    }
}
