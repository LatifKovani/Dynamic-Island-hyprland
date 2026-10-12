import QtQuick
import "../theme"

Rectangle {
    id: root

    signal clearRequested
    signal dismissRequested(var notif)

    property var history: []
    property string iconFontFamily: ""
    property string textFontFamily: ""
    property color moduleColor: TideTheme.card
    property color textPrimary: TideTheme.fg
    property color textSecondary: TideTheme.fgA(0.65)

    // newest first, capped so a long session can't build a huge list
    readonly property var items: history ? history.slice().reverse().slice(0, 30) : []

    radius: 24
    color: moduleColor
    border.width: 1
    border.color: TideTheme.cardBorder

    Item {
        anchors.fill: parent
        anchors.margins: 12

        Text {
            id: heading
            anchors.left: parent.left
            anchors.top: parent.top
            text: "Notifications"
            color: TideTheme.fgA(0.55)
            font.pixelSize: 12
            font.family: root.textFontFamily
            font.weight: Font.DemiBold
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: heading.verticalCenter
            visible: root.items.length > 0
            text: "Clear"
            color: root.textSecondary
            font.pixelSize: 12
            font.family: root.textFontFamily

            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                cursorShape: Qt.PointingHandCursor
                onClicked: root.clearRequested()
            }
        }

        Text {
            anchors.left: parent.left
            anchors.top: heading.bottom
            anchors.topMargin: 12
            visible: root.items.length === 0
            text: "No notifications"
            color: TideTheme.fg
            font.pixelSize: 14
            font.weight: Font.DemiBold
            font.family: root.textFontFamily
        }

        ListView {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: heading.bottom
            anchors.topMargin: 8
            anchors.bottom: parent.bottom
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: root.items

            delegate: Item {
                required property var modelData

                width: ListView.view.width
                height: 40

                Column {
                    anchors.left: parent.left
                    anchors.right: dismissButton.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        text: modelData.summary !== "" ? modelData.summary : modelData.appName
                        color: root.textPrimary
                        font.pixelSize: 13
                        font.family: root.textFontFamily
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: modelData.summary !== "" ? (modelData.appName + (modelData.body !== "" ? "  ·  " + modelData.body.replace(/\n/g, " ") : "")) : modelData.body.replace(/\n/g, " ")
                        color: root.textSecondary
                        font.pixelSize: 11
                        font.family: root.textFontFamily
                        elide: Text.ElideRight
                    }
                }

                Text {
                    id: dismissButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u00d7"
                    color: root.textSecondary
                    font.pixelSize: 16
                    font.family: root.textFontFamily

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.dismissRequested(modelData)
                    }
                }
            }
        }
    }
}
