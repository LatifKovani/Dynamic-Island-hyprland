import QtQuick
import IslandBackend

Text {
    property string textFontFamily: ""

    color: StyleTokens.textMuted
    font.pixelSize: 11
    font.family: textFontFamily
    font.weight: Font.Medium
    leftPadding: 4
}
