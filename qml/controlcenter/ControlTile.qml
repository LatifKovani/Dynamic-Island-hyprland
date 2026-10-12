import QtQuick
import "../theme"

// Capsule tile: round badge on the left, title + subtitle on the right.
// The badge fills with the theme accent while `active`.
Rectangle {
    id: root

    signal clicked
    signal badgeClicked

    property string title: ""
    property string subtitle: ""
    property string iconText: ""
    property string iconFontFamily: ""
    property string textFontFamily: ""
    property bool active: false
    property bool subtitleIsError: false
    // when true the badge itself is a separate button (e.g. Wi-Fi / Bluetooth power toggle)
    property bool badgeToggles: false
    property bool busy: false

    implicitHeight: 48
    height: implicitHeight
    radius: height / 2
    color: tileMouse.containsMouse ? TideTheme.cardHover : TideTheme.card
    border.width: 1
    border.color: TideTheme.cardBorder
    opacity: busy ? 0.6 : 1

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    MouseArea {
        id: tileMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Rectangle {
        id: badge
        anchors.left: parent.left
        anchors.leftMargin: 7
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: 17
        color: root.active ? TideTheme.accent : TideTheme.fgA(0.10)
        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.iconText
            color: root.active ? TideTheme.textOnAccent : TideTheme.fgA(0.85)
            font.pixelSize: 15
            font.family: root.iconFontFamily
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.badgeToggles
            cursorShape: Qt.PointingHandCursor
            onClicked: root.badgeClicked()
        }
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: 9
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Text {
            width: parent.width
            text: root.title
            color: TideTheme.fg
            font.pixelSize: 12
            font.family: root.textFontFamily
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: root.subtitle
            color: root.subtitleIsError ? TideTheme.red : TideTheme.fgA(0.5)
            font.pixelSize: 10
            font.family: root.textFontFamily
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
    }
}
