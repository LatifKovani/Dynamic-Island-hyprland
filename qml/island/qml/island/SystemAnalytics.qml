import QtQuick
import "../theme"
import QtQml as Qml
import Quickshell.Io

// Compact system analytics for the main pill: CPU, Memory, Storage as a vertical stack (140 x 180).
// Polls only while `active` is true. One short shell run per poll returns everything.
Item {
    id: root

    property bool active: false
    property string iconFontFamily: ""
    property string textFontFamily: ""

    // 0..1, -1 until the first reading arrives
    property real cpu: -1
    property real memory: -1
    property real storage: -1
    property string memoryText: ""
    property string storageText: ""

    width: 140
    height: 180

    function gb(value, decimals) {
        return value.toFixed(decimals);
    }

    function cpuTimes(line) {
        const f = line.trim().split(/\s+/).slice(1).map(Number);
        let total = 0;
        for (let i = 0; i < Math.min(8, f.length); i++)
            total += f[i] || 0;
        return {
            total: total,
            idle: (f[3] || 0) + (f[4] || 0)
        };
    }

    function parseStats(text) {
        const lines = text.split("\n");
        if (lines.length < 5)
            return;

        const a = cpuTimes(lines[0]);
        const b = cpuTimes(lines[1]);
        const dTotal = b.total - a.total;
        if (dTotal > 0)
            root.cpu = Math.max(0, Math.min(1, 1 - (b.idle - a.idle) / dTotal));

        const memTotalKb = parseInt(lines[2].split(/\s+/)[1]);
        const memAvailKb = parseInt(lines[3].split(/\s+/)[1]);
        if (memTotalKb > 0) {
            const totalGb = memTotalKb / (1024 * 1024);
            const usedGb = (memTotalKb - memAvailKb) / (1024 * 1024);
            root.memory = Math.max(0, Math.min(1, usedGb / totalGb));
            root.memoryText = gb(usedGb, 1) + " / " + Math.round(totalGb) + " GB";
        }

        const d = lines[4].trim().split(/\s+/).map(Number);
        if (d.length >= 3 && d[1] + d[2] > 0) {
            root.storage = Math.max(0, Math.min(1, d[1] / (d[1] + d[2])));
            const freeGb = d[2] / 1000000000;
            root.storageText = gb(freeGb, freeGb >= 100 ? 0 : 1) + " GB free";
        }
    }

    Process {
        id: statsProcess
        command: ["sh", "-c", [
                'a=$(head -n1 /proc/stat); sleep 0.4; b=$(head -n1 /proc/stat);',
                'echo "$a"; echo "$b";',
                "grep -E '^(MemTotal|MemAvailable):' /proc/meminfo;",
                'df -B1 --output=size,used,avail "$HOME" | tail -n1'
            ].join(" ")]
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.parseStats(text)
        }
    }

    Qml.Timer {
        interval: 2500
        repeat: true
        triggeredOnStart: true
        running: root.active
        onTriggered: {
            if (!statsProcess.running)
                statsProcess.running = true;
        }
    }

    Column {
        x: 0
        y: 0
        width: 140
        height: 180
        spacing: 6

        Repeater {
            model: [
                {
                    name: "CPU",
                    glyph: "\uf2db",
                    color: TideTheme.green,
                    value: root.cpu,
                    sub: "Usage"
                },
                {
                    name: "Memory",
                    glyph: "\uf538",
                    color: TideTheme.blue,
                    value: root.memory,
                    sub: root.memoryText
                },
                {
                    name: "Storage",
                    glyph: "\uf0a0",
                    color: TideTheme.orange,
                    value: root.storage,
                    sub: root.storageText
                }
            ]

            delegate: Item {
                id: cell

                required property var modelData

                width: 140
                height: 56

                Canvas {
                    id: ring
                    x: 0
                    y: 10
                    width: 36
                    height: 36
                    antialiasing: true

                    property real value: cell.modelData.value
                    property color ringColor: cell.modelData.color

                    onValueChanged: requestPaint()
                    onRingColorChanged: requestPaint()
                    Component.onCompleted: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.lineWidth = 4;
                        ctx.lineCap = "round";
                        ctx.strokeStyle = "rgba(255,255,255,0.12)";
                        ctx.beginPath();
                        ctx.arc(18, 18, 15, 0, Math.PI * 2);
                        ctx.stroke();
                        if (value > 0.001) {
                            ctx.strokeStyle = ringColor;
                            ctx.beginPath();
                            ctx.arc(18, 18, 15, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.min(1, value));
                            ctx.stroke();
                        }
                    }
                }

                Text {
                    x: 0
                    y: 10
                    width: 36
                    height: 36
                    text: cell.modelData.glyph
                    color: cell.modelData.color
                    font.family: root.iconFontFamily
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                Text {
                    x: 46
                    y: 2
                    width: 94
                    height: 14
                    text: cell.modelData.name
                    color: TideTheme.fgA(0.6)
                    font.family: root.textFontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

                Text {
                    x: 46
                    y: 16
                    width: 94
                    height: 22
                    text: cell.modelData.value >= 0 ? Math.round(cell.modelData.value * 100) + "%" : "--"
                    color: TideTheme.fg
                    font.family: root.textFontFamily
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    verticalAlignment: Text.AlignVCenter
                }

                Text {
                    x: 46
                    y: 38
                    width: 94
                    height: 14
                    text: cell.modelData.sub
                    color: TideTheme.fgA(0.45)
                    font.family: root.textFontFamily
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
