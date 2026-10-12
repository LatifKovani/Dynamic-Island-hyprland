import QtQuick
import "../theme"

// Slider card: small title, chevron button, dark track with a theme-accent fill
// and the icon sitting inside the fill. No knob; drag anywhere on the track.
Rectangle {
    id: root

    signal interactionStarted
    signal valueMoved(real value)
    signal commitRequested
    signal cancelRequested
    signal opened

    property string title: ""
    property string iconText: ""
    property string iconFontFamily: ""
    property string textFontFamily: ""
    property real value: 0
    property real knobSize: 24
    // when true, clicking the card (anywhere but the slider track) emits `opened`
    property bool openable: false
    property color moduleColor: TideTheme.card
    property color moduleHover: TideTheme.cardHover
    property color trackColor: TideTheme.track
    property color textPrimary: TideTheme.fg
    property color textSecondary: TideTheme.fgA(0.65)
    readonly property bool pressed: sliderArea.pressed

    function clamp01(nextValue) {
        return Math.max(0, Math.min(1, nextValue));
    }

    radius: 22
    color: (sliderArea.containsMouse || cardArea.containsMouse) ? moduleHover : moduleColor
    border.width: 1
    border.color: TideTheme.cardBorder

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    // sits underneath the slider track, so dragging the track never opens the page
    MouseArea {
        id: cardArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.openable
        cursorShape: root.openable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.opened()
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.top: parent.top
        anchors.topMargin: 8
        text: root.title
        color: TideTheme.fgA(0.6)
        font.pixelSize: 11
        font.family: root.textFontFamily
        font.weight: Font.DemiBold
    }

    Rectangle {
        visible: root.openable
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.top: parent.top
        anchors.topMargin: 6
        width: 18
        height: 18
        radius: 9
        color: TideTheme.fgA(0.10)

        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            text: "›"
            color: TideTheme.fgA(0.7)
            font.pixelSize: 13
            font.family: root.textFontFamily
            font.weight: Font.DemiBold
        }
    }

    Rectangle {
        id: sliderTrack
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.bottomMargin: 8
        height: 18
        radius: 9
        color: root.trackColor
        clip: true

        // fill follows the active theme accent
        Rectangle {
            id: fill
            width: root.value <= 0.001 ? 0 : Math.max(height, Math.min(sliderTrack.width, sliderTrack.width * root.value))
            height: parent.height
            radius: parent.radius
            color: TideTheme.accent
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            text: root.iconText
            // dark glyph on the fill, light glyph on the empty track
            color: root.value > 0.001 ? TideTheme.textOnAccent : TideTheme.fgA(0.65)
            font.pixelSize: 12
            font.family: root.iconFontFamily
        }

        MouseArea {
            id: sliderArea
            anchors.fill: parent
            hoverEnabled: true

            function update(mouseX) {
                root.valueMoved(root.clamp01(mouseX / width));
            }

            onPressed: function (mouse) {
                root.interactionStarted();
                update(mouse.x);
            }
            onPositionChanged: function (mouse) {
                if (pressed)
                    update(mouse.x);
            }
            onReleased: root.commitRequested()
            onCanceled: root.cancelRequested()
        }
    }
}
