import QtQuick
import IslandBackend

// One selectable row (output / input device, resolution mode) with an icon badge and a check mark.
Rectangle {
    id: row

    signal picked

    property string label: ""
    property string glyph: ""
    property bool selected: false
    property string iconFontFamily: ""
    property string textFontFamily: ""
    property color baseColor: StyleTokens.module
    property color hoverColor: StyleTokens.moduleHover
    property color selectedColor: StyleTokens.module
    readonly property bool hovered: rowMouse.containsMouse

    height: 36
    radius: 14
    color: selected ? selectedColor : (hovered ? hoverColor : baseColor)
    Behavior on color {
        ColorAnimation {
            duration: StyleTokens.durationFast
        }
    }

    Rectangle {
        id: iconBadge
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        height: 24
        radius: 12
        visible: row.glyph !== ""
        color: row.selected ? StyleTokens.accent : StyleTokens.track
        Text {
            anchors.centerIn: parent
            text: row.glyph
            color: row.selected ? StyleTokens.module : StyleTokens.textSecondary
            font.pixelSize: 13
            font.family: row.iconFontFamily
        }
    }
    Text {
        anchors.left: iconBadge.visible ? iconBadge.right : parent.left
        anchors.leftMargin: iconBadge.visible ? 10 : 14
        anchors.right: checkMark.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: row.label
        color: row.selected ? StyleTokens.textPrimaryBright : StyleTokens.textPrimary
        font.pixelSize: 12
        font.family: row.textFontFamily
        font.weight: row.selected ? Font.DemiBold : Font.Normal
        elide: Text.ElideRight
    }
    Text {
        id: checkMark
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: row.selected
        text: "\u2713"
        color: StyleTokens.accent
        font.pixelSize: 12
        font.family: row.textFontFamily
        font.weight: Font.Bold
    }
    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.picked()
    }
}
