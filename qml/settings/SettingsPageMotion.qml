import QtQuick

SettingsPage {
    SettingsGroup {
        title: "Animation"

        SettingsRow {
            title: "Reduce motion"
            description: "Turns off the pill morph and the fades"
            last: true
            SettingsSwitch {
                checked: UiSettings.reduceMotion
                onToggled: v => UiSettings.reduceMotion = v
            }
        }
    }

    SettingsGroup {
        title: "Timing"

        SettingsSlider {
            title: "Pill morph duration"
            description: "How long the pill takes to grow, shrink and change shape"
            from: 100
            to: 1000
            stepSize: 25
            unit: "ms"
            value: UiSettings.morphDuration
            onMoved: v => UiSettings.morphDuration = v
        }
        SettingsSlider {
            title: "Player card fade in"
            from: 0
            to: 500
            stepSize: 10
            unit: "ms"
            value: UiSettings.cardFadeIn
            onMoved: v => UiSettings.cardFadeIn = v
        }
        SettingsSlider {
            title: "Player card fade out"
            from: 0
            to: 500
            stepSize: 10
            unit: "ms"
            value: UiSettings.cardFadeOut
            onMoved: v => UiSettings.cardFadeOut = v
        }
        SettingsSlider {
            title: "Circle fade"
            description: "Album and status circles appearing and disappearing"
            from: 0
            to: 600
            stepSize: 10
            unit: "ms"
            value: UiSettings.circleFade
            last: true
            onMoved: v => UiSettings.circleFade = v
        }
    }

    SettingsGroup {
        title: "Hover bounce"

        SettingsSlider {
            title: "Circle bounce down"
            description: "How far the album and status circles drop on hover (0 = off)"
            from: 0
            to: 10
            stepSize: 1
            unit: "px"
            value: UiSettings.circleHoverDrop
            onMoved: v => UiSettings.circleHoverDrop = v
        }
        SettingsSlider {
            title: "Circle bounce sideways"
            description: "Status circle moves right, album circle moves left"
            from: 0
            to: 10
            stepSize: 1
            unit: "px"
            value: UiSettings.circleHoverShift
            onMoved: v => UiSettings.circleHoverShift = v
        }
        SettingsSlider {
            title: "Pill bounce down"
            description: "How far the pill drops on hover (0 = off)"
            from: 0
            to: 10
            stepSize: 1
            unit: "px"
            value: UiSettings.pillHoverDrop
            onMoved: v => UiSettings.pillHoverDrop = v
        }
        SettingsSlider {
            title: "Pill grow"
            description: "How much the pill comes forward on hover (100 = off)"
            from: 100
            to: 115
            stepSize: 1
            unit: "%"
            value: Math.round(UiSettings.pillHoverScale * 100)
            onMoved: v => UiSettings.pillHoverScale = v / 100
        }
        SettingsSlider {
            title: "Circles step back"
            description: "How far the circles move outward while the pill is hovered (0 = off)"
            from: 0
            to: 16
            stepSize: 1
            unit: "px"
            value: UiSettings.circleRecedeShift
            onMoved: v => UiSettings.circleRecedeShift = v
        }
        SettingsSlider {
            title: "Circles shrink to"
            description: "Size of the circles while the pill is hovered (100 = no change)"
            from: 60
            to: 100
            stepSize: 1
            unit: "%"
            value: Math.round(UiSettings.circleRecedeScale * 100)
            last: true
            onMoved: v => UiSettings.circleRecedeScale = v / 100
        }
    }

    SettingsGroup {
        SettingsRow {
            title: "Reset Motion"
            description: "Restore the defaults for this page"
            last: true
            Rectangle {
                width: resetLabel.implicitWidth + 28
                height: 32
                radius: 10
                color: SettingsTheme.panelRaised

                Text {
                    id: resetLabel
                    anchors.centerIn: parent
                    text: "Reset"
                    color: SettingsTheme.danger
                    font.pixelSize: 13
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: UiSettings.resetMotion()
                }
            }
        }
    }
}
