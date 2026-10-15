import QtQuick

// A folder drawn in QML, for the file shelf. Independent of the icon theme, so a folder always
// looks the same (and sharp at any size). Designed on a 108 x 108 canvas and scaled to fit.
Item {
    id: root

    property color tint: "#8ab4f8"

    implicitWidth: 108
    implicitHeight: 108

    readonly property real u: Math.min(width, height) / 108
    readonly property color backColor: Qt.darker(tint, 1.35)
    readonly property color frontTop: Qt.lighter(tint, 1.12)
    readonly property color frontBottom: Qt.darker(tint, 1.05)

    Item {
        anchors.centerIn: parent
        width: 108 * root.u
        height: 108 * root.u

        // back panel and its tab
        Rectangle {
            x: 8 * root.u
            y: 16 * root.u
            width: 46 * root.u
            height: 24 * root.u
            radius: 8 * root.u
            color: root.backColor
        }
        Rectangle {
            x: 8 * root.u
            y: 26 * root.u
            width: 92 * root.u
            height: 66 * root.u
            radius: 10 * root.u
            color: root.backColor
        }

        // a sheet of paper peeking out
        Rectangle {
            x: 17 * root.u
            y: 31 * root.u
            width: 74 * root.u
            height: 44 * root.u
            radius: 5 * root.u
            color: "#f2f2f2"
            opacity: 0.9
        }

        // front panel
        Rectangle {
            x: 8 * root.u
            y: 42 * root.u
            width: 92 * root.u
            height: 54 * root.u
            radius: 10 * root.u
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: root.frontTop
                }
                GradientStop {
                    position: 1
                    color: root.frontBottom
                }
            }

            // soft highlight along the top edge
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 6 * root.u
                anchors.rightMargin: 6 * root.u
                height: Math.max(1, 1.5 * root.u)
                radius: height / 2
                color: "#ffffff"
                opacity: 0.35
            }
        }
    }
}
