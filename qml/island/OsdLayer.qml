//-- TODO: Change how notifications come, test with web notification,
import QtQuick
import "../theme"
import IslandBackend

Item {
    id: root

    readonly property var userConfig: UserConfig

    property string iconText: ""
    property real progress: -1
    property string customText: ""
    property var configSource: null
    readonly property var activeConfig: configSource || userConfig
    property string iconFontFamily: activeConfig.iconFontFamily
    property string textFontFamily: activeConfig.textFontFamily
    property string heroFontFamily: activeConfig.heroFontFamily
    property string slideDirection: "none"
    property real transitionProgress: 0
    readonly property bool showProgress: progress >= 0
    readonly property bool showText: progress < 0 && customText !== ""
    property bool showCondition: false
    property real hiddenLeftPadding: 16
    property real hiddenRightPadding: 16
    readonly property real clampedProgress: slideDirection === "right" ? Math.max(0, Math.min(1, transitionProgress)) : (slideDirection === "left" ? Math.max(0, Math.min(1, -transitionProgress)) : 0)
    readonly property real revealProgress: slideDirection === "none" ? 1 : (1 - clampedProgress)
    readonly property real contentX: slideDirection === "right" ? (width + hiddenRightPadding) * clampedProgress : (slideDirection === "left" ? -(width + hiddenLeftPadding) * clampedProgress : 0)

    anchors.fill: parent
    clip: true
    opacity: showCondition ? revealProgress : 0

    Behavior on opacity {
        enabled: slideDirection === "none"

        NumberAnimation {
            duration: showCondition ? 280 : 200
            easing.type: Easing.InOutQuad
        }
    }

    // HUD style: [icon] [=========----] [72%]
    Item {
        x: contentX
        width: parent.width
        height: parent.height
        visible: showProgress

        Item {
            id: osdIconBox
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22

            Text {
                anchors.centerIn: parent
                text: iconText
                color: TideTheme.fg
                font.pixelSize: 15
                font.family: iconFontFamily
            }
        }

        Text {
            id: osdPercent
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 38
            horizontalAlignment: Text.AlignRight
            text: Math.round(Math.max(0, Math.min(1, progress)) * 100) + "%"
            color: TideTheme.fg
            font.pixelSize: 13
            font.family: textFontFamily
            font.weight: Font.DemiBold
        }

        Rectangle {
            id: osdTrack
            anchors.left: osdIconBox.right
            anchors.leftMargin: 12
            anchors.right: osdPercent.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 8
            radius: 4
            color: TideTheme.fgA(0.18)

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, progress))
                height: parent.height
                radius: parent.radius
                color: TideTheme.fg
            }
        }
    }

    Item {
        x: contentX
        width: parent.width
        height: parent.height
        visible: showText

        Row {
            anchors.centerIn: parent
            spacing: 14

            Text {
                text: iconText
                color: TideTheme.fg
                font.pixelSize: 18
                font.family: iconFontFamily
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: customText
                color: TideTheme.fg
                font.pixelSize: 16
                font.family: textFontFamily
                font.weight: Font.DemiBold
                font.letterSpacing: -0.15
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
