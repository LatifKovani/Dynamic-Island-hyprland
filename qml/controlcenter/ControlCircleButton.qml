import QtQuick
import "../theme"

// Round icon button; fills with the theme accent while `active`.
Rectangle {
    id: root

    signal clicked

    property string iconText: ""
    property string iconFontFamily: ""
    property bool active: false
    property bool busy: false

    implicitWidth: 48
    implicitHeight: 48
    width: implicitWidth
    height: implicitHeight
    radius: width / 2
    color: active ? TideTheme.accent : (mouse.containsMouse ? TideTheme.cardHover : TideTheme.card)
    border.width: 1
    border.color: active ? "transparent" : TideTheme.cardBorder
    opacity: busy ? 0.6 : 1

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    Text {
        anchors.centerIn: parent
        text: root.iconText
        color: root.active ? TideTheme.textOnAccent : TideTheme.fgA(0.9)
        font.pixelSize: 16
        font.family: root.iconFontFamily
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
