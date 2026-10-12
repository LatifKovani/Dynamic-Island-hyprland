import QtQuick
import QtQml as Qml
import Quickshell.Widgets

// Theme carousel, same interaction as the wallpaper picker:
// Left/Right/Tab to browse, Enter or click the centre card to apply, Esc to close.
FocusScope {
    id: root

    signal closeRequested

    property bool showCondition: false
    property string iconFontFamily: ""
    property string textFontFamily: ""

    readonly property var themes: TideThemeService.themes
    readonly property string activeId: TideTheme.id

    focus: true
    activeFocusOnTab: true
    anchors.fill: parent
    opacity: showCondition ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: showCondition ? 240 : 120
            easing.type: Easing.InOutQuad
        }
    }

    onShowConditionChanged: {
        if (showCondition) {
            TideThemeService.refresh();
            syncCurrentIndex();
            keyboardFocus.forceActiveFocus();
            focusTimer.restart();
        }
    }
    onThemesChanged: syncCurrentIndex()

    function syncCurrentIndex() {
        for (let i = 0; i < themes.length; i++) {
            if (themes[i].id === activeId) {
                pathView.currentIndex = i;
                return;
            }
        }
    }

    function applyCurrent() {
        if (themes.length === 0)
            return;
        TideThemeService.apply(themes[pathView.currentIndex].id);
        root.closeRequested();
    }

    function moveSelection(step) {
        pathView[step > 0 ? "incrementCurrentIndex" : "decrementCurrentIndex"]();
    }

    function handleKey(event) {
        switch (event.key) {
        case Qt.Key_Tab:
            moveSelection(1);
            event.accepted = true;
            break;
        case Qt.Key_Backtab:
            moveSelection(-1);
            event.accepted = true;
            break;
        case Qt.Key_Right:
            moveSelection(1);
            event.accepted = true;
            break;
        case Qt.Key_Left:
            moveSelection(-1);
            event.accepted = true;
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            applyCurrent();
            event.accepted = true;
            break;
        case Qt.Key_Escape:
            closeRequested();
            event.accepted = true;
            break;
        }
    }

    Qml.Timer {
        id: focusTimer
        interval: 80
        repeat: false
        onTriggered: keyboardFocus.forceActiveFocus()
    }

    TextInput {
        id: keyboardFocus
        anchors.left: parent.left
        anchors.top: parent.top
        width: 1
        height: 1
        opacity: 0
        focus: true
        activeFocusOnTab: false
        Keys.priority: Keys.BeforeItem
        Keys.onShortcutOverride: event => {
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                event.accepted = true;
        }
        Keys.onPressed: event => root.handleKey(event)
    }

    readonly property real topPad: 14
    readonly property real botPad: 8
    readonly property real hPad: 12
    readonly property real headerH: 30
    readonly property real headerGap: 8
    readonly property real labelH: 22
    readonly property real labelGap: 5

    readonly property real slotW: (width - hPad * 2) / 5
    readonly property real cardW: Math.round(slotW * 1.15)
    readonly property real cardH: Math.round(cardW * 0.58)
    readonly property real spacing: slotW * 1.20
    readonly property real sideScale: 0.78
    readonly property real cardAreaH: height - topPad - headerH - headerGap - botPad

    Column {
        anchors.fill: parent
        anchors.topMargin: 10
        anchors.leftMargin: root.hPad
        anchors.rightMargin: root.hPad
        anchors.bottomMargin: 6
        spacing: 6

        Item {
            width: parent.width
            height: 30

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Themes"
                color: TideTheme.fg
                font.pixelSize: 14
                font.family: root.textFontFamily
                font.weight: Font.DemiBold
                opacity: 0.88
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: TideTheme.name
                color: TideTheme.fgA(0.5)
                font.pixelSize: 11
                font.family: root.textFontFamily
            }
        }

        Item {
            width: parent.width
            height: root.cardAreaH

            Text {
                anchors.centerIn: parent
                visible: root.themes.length === 0
                text: TideThemeService.loaded ? "No themes found\nin ~/.config/tide-theme/themes" : "Loading…"
                horizontalAlignment: Text.AlignHCenter
                color: TideTheme.fgA(0.22)
                font.pixelSize: 11
                font.family: root.textFontFamily
                lineHeight: 1.5
            }

            PathView {
                id: pathView
                anchors.fill: parent
                model: root.themes
                visible: root.themes.length > 0
                clip: false

                pathItemCount: Math.min(root.themes.length, 5)
                cacheItemCount: 4
                snapMode: PathView.SnapToItem
                preferredHighlightBegin: 0.5
                preferredHighlightEnd: 0.5
                highlightRangeMode: PathView.StrictlyEnforceRange
                highlightMoveDuration: 200

                path: Path {
                    startX: pathView.width / 2 - root.spacing * 2
                    startY: root.cardH / 2
                    PathLine {
                        x: pathView.width / 2 + root.spacing * 2
                        y: root.cardH / 2
                    }
                }

                delegate: Item {
                    id: del
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: PathView.isCurrentItem
                    readonly property bool onPath: PathView.onPath
                    readonly property var pal: modelData.colors
                    readonly property bool isActive: modelData.id === root.activeId

                    width: root.cardW
                    height: root.cardH + root.labelGap + root.labelH
                    z: isCurrent ? 3 : 1

                    property real sc: isCurrent ? 1.0 : onPath ? root.sideScale : 0.0
                    Behavior on sc {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }
                    property real op: isCurrent ? 1.0 : onPath ? 0.65 : 0.0
                    Behavior on op {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }

                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        width: root.cardW
                        height: root.cardH + root.labelGap + root.labelH
                        scale: del.sc
                        opacity: del.op
                        transformOrigin: Item.Bottom

                        // Mini desktop preview drawn from the palette
                        ClippingRectangle {
                            id: thumb
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: root.cardW
                            height: root.cardH
                            radius: 14
                            color: del.pal.bg

                            // the island
                            Rectangle {
                                anchors.top: parent.top
                                anchors.topMargin: 8
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width * 0.34
                                height: 10
                                radius: 5
                                color: "#000000"
                            }

                            // a fake terminal window
                            Rectangle {
                                x: parent.width * 0.08
                                y: 26
                                width: parent.width * 0.84
                                height: parent.height - 26 - 22
                                radius: 7
                                color: del.pal.bg_alt

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 7
                                    spacing: 4

                                    Row {
                                        spacing: 4
                                        Rectangle { width: 16; height: 4; radius: 2; color: del.pal.green }
                                        Rectangle { width: 30; height: 4; radius: 2; color: del.pal.fg }
                                    }
                                    Row {
                                        spacing: 4
                                        Rectangle { width: 22; height: 4; radius: 2; color: del.pal.magenta }
                                        Rectangle { width: 12; height: 4; radius: 2; color: del.pal.yellow }
                                        Rectangle { width: 26; height: 4; radius: 2; color: del.pal.fg_dim }
                                    }
                                    Row {
                                        spacing: 4
                                        Rectangle { width: 10; height: 4; radius: 2; color: del.pal.blue }
                                        Rectangle { width: 34; height: 4; radius: 2; color: del.pal.cyan }
                                    }
                                }
                            }

                            // accent strip at the bottom
                            Row {
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 7
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 5
                                Repeater {
                                    model: [del.pal.accent, del.pal.accent2, del.pal.red, del.pal.green, del.pal.yellow, del.pal.blue, del.pal.magenta]
                                    delegate: Rectangle {
                                        required property var modelData
                                        width: 9
                                        height: 9
                                        radius: 4.5
                                        color: modelData
                                    }
                                }
                            }
                        }

                        // active ring + badge
                        Rectangle {
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: root.cardW
                            height: root.cardH
                            radius: 14
                            color: "transparent"
                            border.width: del.isActive ? 2.5 : 0
                            border.color: TideTheme.accent

                            Rectangle {
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 7
                                width: 20
                                height: 20
                                radius: 10
                                color: TideTheme.accent
                                visible: del.isActive

                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    font.family: root.iconFontFamily
                                    font.pixelSize: 10
                                    color: TideTheme.pill
                                }
                            }
                        }

                        MouseArea {
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: root.cardW
                            height: root.cardH
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (del.isCurrent)
                                    root.applyCurrent();
                                else
                                    pathView.currentIndex = del.index;
                            }
                        }

                        Text {
                            anchors.top: thumb.bottom
                            anchors.topMargin: root.labelGap
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: root.cardW - 4
                            text: del.modelData.name
                            color: del.isCurrent ? TideTheme.fg : TideTheme.fgA(0.5)
                            font.pixelSize: del.isCurrent ? 11 : 10
                            font.family: root.textFontFamily
                            font.weight: del.isCurrent ? Font.Medium : Font.Normal
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }
        }
    }
}
