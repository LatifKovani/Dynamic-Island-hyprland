import QtQuick
import "../theme"
import IslandBackend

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
    property color moduleColor: StyleTokens.module
    property color moduleHover: StyleTokens.moduleHover
    property color trackColor: StyleTokens.track
    property color textPrimary: StyleTokens.textPrimary
    property color textSecondary: StyleTokens.textSecondary
    readonly property bool pressed: sliderArea.pressed

    function clamp01(nextValue) {
        return Math.max(0, Math.min(1, nextValue));
    }

    radius: 24
    color: (sliderArea.containsMouse || cardArea.containsMouse) ? moduleHover : moduleColor

    Behavior on color {
        ColorAnimation {
            duration: StyleTokens.durationControl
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

    Item {
        anchors.fill: parent
        anchors.margins: 12

        Text {
            anchors.left: parent.left
            anchors.top: parent.top
            text: root.title
            color: root.textPrimary
            font.pixelSize: 13
            font.family: root.textFontFamily
            font.weight: Font.DemiBold
        }

        Text {
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.openable
            text: "\u203a"
            color: StyleTokens.textSubtle
            font.pixelSize: 17
            font.family: root.textFontFamily
            font.weight: Font.DemiBold
        }

        Rectangle {
            id: sliderTrack
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 22
            radius: 11
            color: root.trackColor
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10
                width: 18
                height: 18
                radius: 9
                color: StyleTokens.transparent

                Text {
                    anchors.centerIn: parent
                    text: root.iconText
                    color: root.textSecondary
                    font.pixelSize: 13
                    font.family: root.iconFontFamily
                }
            }

            Rectangle {
                width: root.value <= 0.001 ? 0 : Math.max(34, Math.min(sliderTrack.width, sliderTrack.width * root.value + 1))
                height: parent.height
                radius: parent.radius
                color: StyleTokens.textPrimary
            }

            Rectangle {
                x: Math.max(0, Math.min(parent.width - width, parent.width * root.value - width / 2))
                y: -1
                width: root.knobSize
                height: root.knobSize
                radius: root.knobSize / 2
                color: StyleTokens.white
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
}
