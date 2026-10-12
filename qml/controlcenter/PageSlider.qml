import QtQuick
import IslandBackend

// Thin pill slider used on the Display / Sound pages (accent fill, icon on the left).
// Bind `value` (0..1); react to `moved` while dragging and `committed` on release.
Item {
    id: root

    signal moved(real value)
    signal committed
    signal iconClicked

    property real value: 0
    property string iconText: ""
    property string iconFontFamily: ""
    property string textFontFamily: ""
    property bool showPercent: true
    property string valueText: ""
    property color fillColor: StyleTokens.accent
    property color trackColor: StyleTokens.track
    property bool dimmed: false
    readonly property bool pressed: area.pressed

    implicitHeight: 24
    height: implicitHeight
    opacity: dimmed ? 0.45 : 1

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: percentLabel.visible ? percentLabel.left : parent.right
        anchors.rightMargin: percentLabel.visible ? 10 : 0
        anchors.verticalCenter: parent.verticalCenter
        height: 22
        radius: 11
        color: root.trackColor
        clip: true

        Rectangle {
            width: root.value <= 0.001 ? 0 : Math.max(height, Math.min(track.width, track.width * root.value))
            height: parent.height
            radius: parent.radius
            color: root.fillColor
            Behavior on width {
                enabled: !area.pressed
                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }
        }

        Text {
            id: icon
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.iconText
            // dark glyph sits on the fill, light glyph on the empty track
            color: root.value > 0.001 ? StyleTokens.module : StyleTokens.textSecondary
            font.pixelSize: 13
            font.family: root.iconFontFamily
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            enabled: !root.dimmed

            function update(mx) {
                root.moved(Math.max(0, Math.min(1, mx / width)));
            }
            onPressed: function (mouse) {
                if (mouse.x < 30 && root.iconText !== "") {
                    // icon area toggles mute instead of dragging
                    iconPress = true;
                    return;
                }
                iconPress = false;
                update(mouse.x);
            }
            onPositionChanged: function (mouse) {
                if (pressed && !iconPress)
                    update(mouse.x);
            }
            onReleased: function (mouse) {
                if (iconPress) {
                    if (mouse.x < 30)
                        root.iconClicked();
                    iconPress = false;
                    return;
                }
                root.committed();
            }
            onCanceled: {
                if (!iconPress)
                    root.committed();
                iconPress = false;
            }
            property bool iconPress: false
        }
    }

    Text {
        id: percentLabel
        visible: root.showPercent
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        horizontalAlignment: Text.AlignRight
        text: root.valueText !== "" ? root.valueText : Math.round(root.value * 100) + "%"
        color: StyleTokens.textMuted
        font.pixelSize: 10
        font.family: root.textFontFamily
        font.weight: Font.Medium
    }
}
