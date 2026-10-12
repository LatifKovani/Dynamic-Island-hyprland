import QtQuick
import "../theme"
import IslandBackend

// Right-hand circle: ring = battery level, glyph inside = Wi-Fi state. Click opens the control center.
Item {
    id: root

    signal clicked

    property int batteryCapacity: 0
    property bool isCharging: false
    property string iconFontFamily: ""
    property bool wifiConnected: false
    property real hoverDrop: 4
    property real hoverShiftX: 3
    property bool reduceMotion: false
    // while the pointer is on the main pill the circles step back: a bit further out and smaller
    property bool receded: false
    property real recedeShiftX: 0
    property real recedeScale: 0.88
    readonly property bool hovered: mouseArea.containsMouse

    readonly property real level: Math.max(0, Math.min(100, batteryCapacity)) / 100
    readonly property color ringColor: isCharging ? StyleTokens.success : (batteryCapacity <= 15 ? StyleTokens.danger : TideTheme.accent)

    width: 34
    height: 34

    // Hovering opens the control center after a delay (handled by the window); until then the
    // circle bounces down and a bit to the right. Only the drawing moves, the item and its hit
    // area stay put (the hit area is stretched into the bounce area) so the hover never flickers.
    Item {
        id: body
        width: root.width
        height: root.height
        x: root.hovered ? root.hoverShiftX : (root.receded ? root.recedeShiftX : 0)
        y: root.hovered ? root.hoverDrop : 0
        scale: mouseArea.pressed ? 0.92 : (root.receded && !root.hovered ? root.recedeScale : 1.0)

        Behavior on x {
            NumberAnimation {
                duration: root.reduceMotion ? 0 : (root.hovered ? 300 : 200)
                easing.type: root.hovered ? Easing.OutBack : Easing.OutCubic
                easing.overshoot: 2.4
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: root.reduceMotion ? 0 : (root.hovered ? 300 : 200)
                easing.type: root.hovered ? Easing.OutBack : Easing.OutCubic
                easing.overshoot: 2.4
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: root.reduceMotion ? 0 : 220
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: StyleTokens.black
        }

        Canvas {
            id: ring
            anchors.fill: parent
            antialiasing: true

            property real progress: root.level
            property color arcColor: root.ringColor

            onProgressChanged: requestPaint()
            onArcColorChanged: requestPaint()
            onWidthChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const lw = 2.5;
                const r = (Math.min(width, height) - lw) / 2 - 1;
                const cx = width / 2;
                const cy = height / 2;
                const top = -Math.PI / 2;
                const full = Math.PI * 2;

                // The filled arc is centred on the top and widens symmetrically; the empty part is
                // therefore centred on the bottom and grows up the left and right sides as the
                // battery drains (like the iPhone concept).
                const half = Math.max(0, Math.min(1, progress)) * Math.PI;
                const fillStart = top - half;
                const fillEnd = top + half;

                // empty part: a dotted track from the end of the arc round the bottom to its start
                if (progress < 0.999) {
                    const emptySpan = full - 2 * half;
                    const dots = Math.max(0, Math.round(emptySpan * r / 3.2));
                    ctx.fillStyle = TideTheme.fgA(0.45);
                    for (let i = 0; i <= dots; i++) {
                        const a = fillEnd + (dots === 0 ? 0 : emptySpan * i / dots);
                        ctx.beginPath();
                        ctx.arc(cx + r * Math.cos(a), cy + r * Math.sin(a), 0.9, 0, full);
                        ctx.fill();
                    }
                }

                if (progress > 0.001) {
                    ctx.lineWidth = lw;
                    ctx.lineCap = "round";
                    ctx.strokeStyle = arcColor;
                    ctx.beginPath();
                    if (progress >= 0.999)
                        ctx.arc(cx, cy, r, 0, full);
                    else
                        ctx.arc(cx, cy, r, fillStart, fillEnd);
                    ctx.stroke();
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: "\uf1eb"
            font.family: root.iconFontFamily
            font.pixelSize: 13
            color: TideTheme.fg
            opacity: root.wifiConnected ? 0.95 : 0.35
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.leftMargin: -Math.max(0, -root.hoverShiftX)
        anchors.rightMargin: -Math.max(0, root.hoverShiftX)
        anchors.bottomMargin: -root.hoverDrop
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
