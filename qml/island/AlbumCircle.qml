import QtQuick
import Quickshell.Widgets

// Left-hand circle: album art of the active player. Hovering it opens the player card after a
// delay (handled by the window); until then the circle bounces down and a bit to the left to show
// "this is what you're about to open". Only the drawing moves: the item and its hit area stay
// put (the hit area is stretched into the bounce area), so the hover never flickers.
Item {
    id: root

    signal clicked

    property string artSource: ""
    property string iconFontFamily: ""
    property real hoverDrop: 4
    property real hoverShiftX: -3
    property bool reduceMotion: false
    // while the pointer is on the main pill the circles step back: a bit further out and smaller
    property bool receded: false
    property real recedeShiftX: 0
    property real recedeScale: 0.88
    readonly property bool hovered: mouseArea.containsMouse

    width: 34
    height: 34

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
            color: "#1c1c1e"
        }

        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: width / 2
            color: "transparent"

            Image {
                id: art
                anchors.fill: parent
                source: root.artSource
                sourceSize: Qt.size(96, 96)
                fillMode: Image.PreserveAspectCrop
                smooth: true
                asynchronous: true
                cache: true
            }
        }

        Text {
            anchors.centerIn: parent
            visible: art.status !== Image.Ready
            text: ""
            font.family: root.iconFontFamily
            font.pixelSize: 13
            color: "white"
            opacity: 0.6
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
