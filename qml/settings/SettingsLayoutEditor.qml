import QtQuick
import IslandBackend
import "../controlcenter/CcLayout.js" as CcLayout

// Visual editor for the control center grid. It draws the same grid the real panel uses (scaled
// down) and edits it in place:
//   drag a control to move it, pull its bottom-right corner to resize it, right-click for the
//   sizes it supports, click the red badge to remove it. Removed controls wait in the tray below.
//   With one selected: arrow keys nudge it, [ and ] step through its sizes, Delete removes it.
// Every change goes out through `edited(layout, cols)`; the owner stores it and passes it back in.
Item {
    id: root

    property var layout: []
    property int cols: CcLayout.DEFAULT_COLS
    property bool showHeader: true
    signal edited(var layout, int cols)

    // ---- geometry (everything is the real panel scaled by `gridScale`) ----
    readonly property real framePad: 14
    readonly property real canvasW: 308
    readonly property real gridScale: canvasW / CcLayout.PANEL_INNER
    readonly property real gap: CcLayout.GAP * gridScale
    readonly property real cellW: (canvasW - (cols - 1) * gap) / cols
    readonly property real rowH: CcLayout.ROW_H * gridScale
    readonly property real pitchX: cellW + gap
    readonly property real pitchY: rowH + gap
    readonly property real headerBand: showHeader ? 28 * gridScale + gap : 0

    // ---- state ----
    property string selected: ""
    // "" | "move" | "resize" while the pointer is down on a control
    property string mode: ""
    property string dragId: ""
    property real dragX: 0
    property real dragY: 0
    property real grabX: 0
    property real grabY: 0
    property real pressX: 0
    property real pressY: 0
    property var startLayout: null
    property var working: null
    property var history: []
    property int historyCount: 0
    property string menuId: ""
    property real menuX: 0
    property real menuY: 0
    property string notice: ""

    // the saved layout, repaired (a hand-edited file can't break the editor)
    readonly property var base: CcLayout.sanitize(layout, cols)
    // what is drawn: the live preview while dragging, the saved layout otherwise
    readonly property var shown: working ? working : base
    // ids on the panel. Only replaced when the set of controls changes (not when one moves), so
    // the blocks are kept and their move animations can play
    property var ids: []
    readonly property var missingIds: CcLayout.missing(base)
    readonly property int rowsShown: Math.min(CcLayout.MAX_ROWS, Math.max(CcLayout.rowsOf(shown) + 1, 3))
    readonly property real gridH: rowsShown * pitchY - gap

    implicitHeight: layoutTitle.height + 8 + toolbar.height + 14 + frame.height + 18 + tray.height + 12 + hint.height
    width: parent ? parent.width : 400
    height: implicitHeight
    activeFocusOnTab: true

    function idKey(list) {
        return list.slice().sort().join("|");
    }
    function syncIds() {
        const next = base.map(it => it.id);
        if (idKey(next) !== idKey(ids))
            ids = next;
    }
    onBaseChanged: syncIds()
    Component.onCompleted: syncIds()

    // ---- geometry helpers ----
    function px(item) {
        const r = CcLayout.rect(item, cols, CcLayout.PANEL_INNER);
        return {
            x: r.x * gridScale,
            y: r.y * gridScale,
            w: r.w * gridScale,
            h: r.h * gridScale,
            round: r.round
        };
    }
    function span(item) {
        return {
            x: item.x * pitchX,
            y: item.y * pitchY,
            w: item.w * pitchX - gap,
            h: item.h * pitchY - gap
        };
    }
    function clampTo(v, lo, hi) {
        return Math.max(lo, Math.min(hi, v));
    }
    function same(a, b) {
        return JSON.stringify(a) === JSON.stringify(b);
    }

    // ---- editing ----
    function commit(next, nextCols) {
        const c = nextCols === undefined ? cols : nextCols;
        if (same(next, base) && c === cols)
            return;
        const h = history.slice();
        h.push({
            layout: base,
            cols: cols
        });
        if (h.length > 40)
            h.shift();
        history = h;
        historyCount = h.length;
        root.edited(next, c);
    }
    function undo() {
        if (history.length === 0)
            return;
        const h = history.slice();
        const prev = h.pop();
        history = h;
        historyCount = h.length;
        selected = "";
        root.edited(prev.layout, prev.cols);
    }
    function setCols(n) {
        if (n === cols)
            return;
        commit(CcLayout.sanitize(base, n, cols), n);
    }
    function tidyUp() {
        commit(CcLayout.tidy(base));
    }
    function resetLayout() {
        selected = "";
        commit(CcLayout.defaultLayout(cols));
    }
    function removeControl(id) {
        if (selected === id)
            selected = "";
        commit(CcLayout.remove(base, id));
    }
    function addControl(id) {
        const next = CcLayout.add(base, id, cols);
        if (!next) {
            flash("There is no room left on the panel for that control");
            return;
        }
        selected = id;
        commit(next);
    }
    function applySize(id, w, h) {
        const it = CcLayout.byId(base, id);
        if (!it)
            return;
        const next = CcLayout.place(base, id, it.x, it.y, w, h, cols);
        if (next)
            commit(next);
        else
            flash("That size would make the panel too tall");
    }
    function nudge(dx, dy) {
        const it = CcLayout.byId(base, selected);
        if (!it)
            return;
        const next = CcLayout.place(base, selected, it.x + dx, it.y + dy, it.w, it.h, cols);
        if (next)
            commit(next);
    }
    function stepSelected(direction) {
        const it = CcLayout.byId(base, selected);
        const size = CcLayout.stepSize(base, selected, cols, direction);
        if (it && size)
            applySize(selected, size.w, size.h);
    }
    function flash(text) {
        notice = text;
        noticeTimer.restart();
    }

    // ---- pointer gestures ----
    function beginMove(id, x, y) {
        const it = CcLayout.byId(base, id);
        if (!it)
            return;
        const r = px(it);
        startLayout = base;
        working = base;
        dragId = id;
        mode = "move";
        grabX = x - r.x;
        grabY = y - r.y;
        dragX = r.x;
        dragY = r.y;
    }
    function moveTo(x, y) {
        const it = CcLayout.byId(startLayout, dragId);
        if (!it || mode !== "move")
            return;
        const r = px(it);
        const s = span(it);
        dragX = clampTo(x - grabX, 0, canvasW - r.w);
        dragY = clampTo(y - grabY, 0, gridH + pitchY - r.h);
        // the cell the dragged control's centre is over decides where it lands
        const cx = Math.round((dragX + r.w / 2 - s.w / 2) / pitchX);
        const cy = Math.round((dragY + r.h / 2 - s.h / 2) / pitchY);
        const next = CcLayout.place(startLayout, dragId, cx, cy, it.w, it.h, cols);
        if (next)
            working = next;
    }
    function beginResize(id, x, y) {
        if (!CcLayout.byId(base, id))
            return;
        startLayout = base;
        working = base;
        dragId = id;
        mode = "resize";
        pressX = x;
        pressY = y;
    }
    function resizeTo(x, y) {
        const it = CcLayout.byId(startLayout, dragId);
        if (!it || mode !== "resize")
            return;
        const w = Math.round(it.w + (x - pressX) / pitchX);
        const h = Math.round(it.h + (y - pressY) / pitchY);
        const next = CcLayout.place(startLayout, dragId, it.x, it.y, w, h, cols);
        if (next)
            working = next;
    }
    function finishGesture() {
        const next = working;
        const was = mode;
        mode = "";
        dragId = "";
        working = null;
        startLayout = null;
        if (was !== "" && next)
            commit(next);
    }

    // ---- right-click size menu ----
    function openMenu(id, x, y) {
        menuId = id;
        const count = CcLayout.sizes(id, cols).length;
        menuX = clampTo(x, 0, Math.max(0, root.width - 120));
        menuY = clampTo(y, 0, Math.max(0, root.height - (count * 30 + 12)));
    }
    function closeMenu() {
        menuId = "";
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            closeMenu();
            selected = "";
            event.accepted = true;
            return;
        }
        if (selected === "")
            return;
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Left:
            nudge(-1, 0);
            break;
        case Qt.Key_Right:
            nudge(1, 0);
            break;
        case Qt.Key_Up:
            nudge(0, -1);
            break;
        case Qt.Key_Down:
            nudge(0, 1);
            break;
        case Qt.Key_BracketLeft:
            stepSelected(-1);
            break;
        case Qt.Key_BracketRight:
            stepSelected(1);
            break;
        case Qt.Key_Delete:
        case Qt.Key_Backspace:
            removeControl(selected);
            break;
        default:
            event.accepted = false;
        }
    }

    Timer {
        id: noticeTimer
        interval: 3200
        onTriggered: root.notice = ""
    }

    // ================= toolbar =================
    Text {
        id: layoutTitle
        x: 4
        text: "Layout"
        color: SettingsTheme.muted
        font.pixelSize: 12
    }

    Item {
        id: toolbar
        anchors.top: layoutTitle.bottom
        anchors.topMargin: 8
        width: parent.width
        height: 32

        Row {
            id: toolRow
            spacing: 6
            anchors.verticalCenter: parent.verticalCenter

            Repeater {
                model: [5, 6, 7, 8, 9]

                delegate: Rectangle {
                    required property int modelData
                    readonly property bool selectedCols: modelData === root.cols

                    width: 28
                    height: 28
                    radius: 14
                    color: selectedCols ? SettingsTheme.accent : (colMouse.containsMouse ? SettingsTheme.track : SettingsTheme.panelRaised)

                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: parent.selectedCols ? SettingsTheme.accentText : SettingsTheme.text
                        font.pixelSize: 12
                        font.weight: parent.selectedCols ? Font.DemiBold : Font.Normal
                    }
                    MouseArea {
                        id: colMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.setCols(parent.modelData)
                    }
                }
            }

            Item {
                width: 4
                height: 1
            }

            Repeater {
                model: [
                    {
                        label: "Tidy",
                        action: "tidy"
                    },
                    {
                        label: "Undo",
                        action: "undo"
                    },
                    {
                        label: "Reset",
                        action: "reset"
                    }
                ]

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool usable: modelData.action !== "undo" || root.historyCount > 0

                    width: toolLabel.implicitWidth + 24
                    height: 28
                    radius: 14
                    color: toolMouse.containsMouse && usable ? SettingsTheme.track : SettingsTheme.panelRaised
                    opacity: usable ? 1 : 0.4

                    Text {
                        id: toolLabel
                        anchors.centerIn: parent
                        text: parent.modelData.label
                        color: parent.modelData.action === "reset" ? SettingsTheme.danger : SettingsTheme.text
                        font.pixelSize: 12
                    }
                    MouseArea {
                        id: toolMouse
                        anchors.fill: parent
                        enabled: parent.usable
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const a = parent.modelData.action;
                            if (a === "tidy")
                                root.tidyUp();
                            else if (a === "undo")
                                root.undo();
                            else
                                root.resetLayout();
                        }
                    }
                }
            }
        }

        Text {
            anchors.right: parent.right
            anchors.left: toolRow.right
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: "Drag to move · corner to resize · right-click for sizes"
            color: SettingsTheme.muted
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }

    // ================= canvas =================
    Rectangle {
        id: frame
        anchors.top: toolbar.bottom
        anchors.topMargin: 14
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.canvasW + 2 * root.framePad
        height: root.framePad * 2 + root.headerBand + root.gridH
        radius: 30
        color: "#000000"
        border.width: 1
        border.color: SettingsTheme.border

        // clicking empty canvas clears the selection
        MouseArea {
            anchors.fill: parent
            onPressed: {
                root.forceActiveFocus();
                root.selected = "";
                root.closeMenu();
            }
        }

        Rectangle {
            visible: root.showHeader
            x: root.framePad
            y: root.framePad
            width: root.canvasW
            height: 28 * root.gridScale
            radius: height / 2
            color: SettingsTheme.panel

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Clock · Date"
                color: SettingsTheme.muted
                font.pixelSize: 10
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Battery"
                color: SettingsTheme.muted
                font.pixelSize: 10
            }
        }

        Item {
            id: gridArea
            x: root.framePad
            y: root.framePad + root.headerBand
            width: root.canvasW
            height: root.gridH

            // empty slots
            Repeater {
                model: root.rowsShown * root.cols

                delegate: Rectangle {
                    required property int index

                    x: (index % root.cols) * root.pitchX
                    y: Math.floor(index / root.cols) * root.pitchY
                    width: root.cellW
                    height: root.rowH
                    radius: Math.min(width, height) / 2
                    color: SettingsTheme.panel
                    opacity: 0.55
                }
            }

            // where the dragged control will land
            Rectangle {
                readonly property var item: root.mode !== "" ? CcLayout.byId(root.shown, root.dragId) : null
                readonly property var r: item ? root.px(item) : null

                visible: root.mode === "move" && item !== null
                x: r ? r.x : 0
                y: r ? r.y : 0
                width: r ? r.w : 0
                height: r ? r.h : 0
                radius: r && r.round ? width / 2 : Math.min(height / 2, 20)
                color: "transparent"
                border.width: 2
                border.color: SettingsTheme.accent
                opacity: 0.55
                z: 0
            }

            Repeater {
                model: root.ids

                delegate: Item {
                    id: blk

                    required property string modelData
                    readonly property var meta: CcLayout.info(modelData)
                    readonly property string kind: meta ? meta.kind : "tile"
                    readonly property var item: CcLayout.byId(root.shown, modelData)
                    readonly property var r: item ? root.px(item) : ({
                            x: 0,
                            y: 0,
                            w: 0,
                            h: 0,
                            round: false
                        })
                    readonly property bool moving: root.mode === "move" && root.dragId === modelData
                    readonly property bool resizing: root.mode === "resize" && root.dragId === modelData
                    readonly property bool isSelected: root.selected === modelData
                    readonly property var lim: CcLayout.limits(modelData, root.cols)
                    readonly property bool resizable: lim.minW !== lim.maxW || lim.minH !== lim.maxH
                    readonly property bool narrow: width < 70

                    visible: item !== null
                    x: moving ? root.dragX : r.x
                    y: moving ? root.dragY : r.y
                    width: r.w
                    height: r.h
                    z: moving || resizing ? 20 : (isSelected ? 10 : 1)

                    Behavior on x {
                        enabled: !blk.moving
                        NumberAnimation {
                            duration: 130
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on y {
                        enabled: !blk.moving
                        NumberAnimation {
                            duration: 130
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on width {
                        NumberAnimation {
                            duration: 130
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on height {
                        NumberAnimation {
                            duration: 130
                            easing.type: Easing.OutCubic
                        }
                    }

                    Rectangle {
                        id: body
                        anchors.fill: parent
                        radius: blk.r.round ? width / 2 : (blk.kind === "list" ? 16 : Math.min(height / 2, 20))
                        color: blk.kind === "circle" && blk.meta && blk.meta.active ? SettingsTheme.accent : SettingsTheme.panelRaised
                        border.width: blk.isSelected ? 2 : 1
                        border.color: blk.isSelected ? SettingsTheme.accent : SettingsTheme.border
                        opacity: blk.moving ? 0.88 : 1

                        // circle (and a tile squeezed to one cell): just the glyph
                        Text {
                            visible: blk.kind === "circle" || (blk.kind === "tile" && blk.narrow)
                            anchors.centerIn: parent
                            text: blk.meta ? blk.meta.glyph : ""
                            color: blk.meta && blk.meta.active && blk.kind === "circle" ? SettingsTheme.accentText : SettingsTheme.text
                            font.family: UserConfig.iconFontFamily
                            font.pixelSize: 14
                        }

                        // tile: round badge + title / subtitle
                        Rectangle {
                            id: badge
                            visible: blk.kind === "tile" && !blk.narrow
                            x: 5
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.height - 10
                            height: width
                            radius: width / 2
                            color: blk.meta && blk.meta.active ? SettingsTheme.accent : SettingsTheme.track

                            Text {
                                anchors.centerIn: parent
                                text: blk.meta ? blk.meta.glyph : ""
                                color: blk.meta && blk.meta.active ? SettingsTheme.accentText : SettingsTheme.text
                                font.family: UserConfig.iconFontFamily
                                font.pixelSize: 12
                            }
                        }
                        Column {
                            visible: blk.kind === "tile" && !blk.narrow
                            anchors.left: badge.right
                            anchors.leftMargin: 7
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                width: parent.width
                                text: blk.meta ? blk.meta.label : ""
                                color: SettingsTheme.text
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                visible: text !== ""
                                text: blk.meta ? blk.meta.subtitle : ""
                                color: SettingsTheme.muted
                                font.pixelSize: 9
                                elide: Text.ElideRight
                            }
                        }

                        // slider: label over a track with a fill
                        Text {
                            visible: blk.kind === "slider"
                            x: 12
                            y: 5
                            text: blk.meta ? blk.meta.label : ""
                            color: SettingsTheme.muted
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                        Rectangle {
                            visible: blk.kind === "slider"
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.bottomMargin: 6
                            height: 11
                            radius: 6
                            color: SettingsTheme.track

                            Rectangle {
                                width: parent.width * 0.55
                                height: parent.height
                                radius: parent.radius
                                color: SettingsTheme.accent
                            }
                        }

                        // list: heading + a few placeholder rows
                        Text {
                            visible: blk.kind === "list"
                            x: 12
                            y: 8
                            text: blk.meta ? blk.meta.label : ""
                            color: SettingsTheme.muted
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                        Column {
                            visible: blk.kind === "list"
                            x: 10
                            y: 26
                            width: parent.width - 20
                            spacing: 4

                            Repeater {
                                model: Math.max(0, Math.min(4, Math.floor((blk.height - 32) / 18)))

                                delegate: Rectangle {
                                    width: parent.width
                                    height: 14
                                    radius: 7
                                    color: SettingsTheme.track
                                    opacity: 0.7
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: grab
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        // the settings page is a Flickable: without this, dragging up scrolls the page
                        // instead of moving the control
                        preventStealing: true
                        cursorShape: blk.moving ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        onPressed: mouse => {
                            root.forceActiveFocus();
                            root.closeMenu();
                            root.selected = blk.modelData;
                            if (mouse.button === Qt.RightButton) {
                                const p = grab.mapToItem(root, mouse.x, mouse.y);
                                root.openMenu(blk.modelData, p.x, p.y);
                                return;
                            }
                            const g = grab.mapToItem(gridArea, mouse.x, mouse.y);
                            root.beginMove(blk.modelData, g.x, g.y);
                        }
                        onPositionChanged: mouse => {
                            if (!pressed || root.mode !== "move")
                                return;
                            const g = grab.mapToItem(gridArea, mouse.x, mouse.y);
                            root.moveTo(g.x, g.y);
                        }
                        onReleased: root.finishGesture()
                        onCanceled: root.finishGesture()
                    }

                    // resize handle (bottom-right corner of the selected control)
                    Rectangle {
                        visible: blk.isSelected && blk.resizable && !blk.moving
                        x: parent.width - width + 3
                        y: parent.height - height + 3
                        width: 14
                        height: 14
                        radius: 7
                        color: SettingsTheme.accent
                        border.width: 2
                        border.color: "#000000"

                        MouseArea {
                            id: handle
                            anchors.fill: parent
                            anchors.margins: -4
                            preventStealing: true
                            cursorShape: Qt.SizeFDiagCursor
                            onPressed: mouse => {
                                root.forceActiveFocus();
                                const g = handle.mapToItem(gridArea, mouse.x, mouse.y);
                                root.beginResize(blk.modelData, g.x, g.y);
                            }
                            onPositionChanged: mouse => {
                                if (!pressed)
                                    return;
                                const g = handle.mapToItem(gridArea, mouse.x, mouse.y);
                                root.resizeTo(g.x, g.y);
                            }
                            onReleased: root.finishGesture()
                            onCanceled: root.finishGesture()
                        }
                    }

                    // remove badge
                    Rectangle {
                        visible: blk.isSelected && !blk.moving && !blk.resizing
                        x: -6
                        y: -6
                        width: 18
                        height: 18
                        radius: 9
                        color: SettingsTheme.danger
                        border.width: 2
                        border.color: "#000000"

                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 2
                            radius: 1
                            color: "#ffffff"
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -3
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.removeControl(blk.modelData)
                        }
                    }
                }
            }
        }
    }

    // ================= tray =================
    Item {
        id: tray
        anchors.top: frame.bottom
        anchors.topMargin: 18
        width: parent.width
        height: trayLabel.height + 8 + (root.missingIds.length > 0 ? trayFlow.height : emptyText.height) + (root.notice !== "" ? noticeText.height + 6 : 0)

        Text {
            id: trayLabel
            text: "Add a control"
            color: SettingsTheme.muted
            font.pixelSize: 12
        }

        Text {
            id: emptyText
            visible: root.missingIds.length === 0
            anchors.top: trayLabel.bottom
            anchors.topMargin: 8
            text: "Every control is already on the panel"
            color: SettingsTheme.muted
            font.pixelSize: 12
            opacity: 0.7
        }

        Flow {
            id: trayFlow
            visible: root.missingIds.length > 0
            anchors.top: trayLabel.bottom
            anchors.topMargin: 8
            width: parent.width
            spacing: 8

            Repeater {
                model: root.missingIds

                delegate: Rectangle {
                    required property string modelData
                    readonly property var meta: CcLayout.info(modelData)
                    readonly property var size: CcLayout.defaultSize(modelData, root.cols)

                    width: chipRow.implicitWidth + 24
                    height: 34
                    radius: 17
                    color: chipMouse.containsMouse ? SettingsTheme.track : SettingsTheme.panelRaised

                    Row {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.parent.meta ? parent.parent.meta.glyph : ""
                            color: SettingsTheme.text
                            font.family: UserConfig.iconFontFamily
                            font.pixelSize: 13
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.parent.meta ? parent.parent.meta.label : ""
                            color: SettingsTheme.text
                            font.pixelSize: 12
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.parent.size.w + "×" + parent.parent.size.h
                            color: SettingsTheme.muted
                            font.pixelSize: 11
                        }
                    }
                    MouseArea {
                        id: chipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.addControl(parent.modelData)
                    }
                }
            }
        }

        Text {
            id: noticeText
            visible: root.notice !== ""
            anchors.top: root.missingIds.length > 0 ? trayFlow.bottom : emptyText.bottom
            anchors.topMargin: 6
            text: root.notice
            color: SettingsTheme.danger
            font.pixelSize: 12
        }
    }

    Text {
        id: hint
        anchors.top: tray.bottom
        anchors.topMargin: 12
        width: parent.width
        text: "With one selected: arrow keys nudge it, [ and ] step through its sizes, Delete removes it."
        color: SettingsTheme.muted
        font.pixelSize: 11
        wrapMode: Text.WordWrap
        opacity: 0.8
    }

    // ================= size menu =================
    MouseArea {
        anchors.fill: parent
        visible: root.menuId !== ""
        z: 99
        acceptedButtons: Qt.AllButtons
        onPressed: root.closeMenu()
    }

    Rectangle {
        id: menu
        visible: root.menuId !== ""
        z: 100
        x: root.menuX
        y: root.menuY
        width: 120
        height: menuCol.height + 12
        radius: 12
        color: SettingsTheme.panelRaised
        border.width: 1
        border.color: SettingsTheme.border

        Column {
            id: menuCol
            x: 6
            y: 6
            width: parent.width - 12

            Repeater {
                model: root.menuId !== "" ? CcLayout.sizes(root.menuId, root.cols) : []

                delegate: Rectangle {
                    required property var modelData
                    readonly property var cur: CcLayout.byId(root.base, root.menuId)
                    readonly property bool current: cur !== null && cur.w === modelData.w && cur.h === modelData.h

                    width: parent.width
                    height: 30
                    radius: 8
                    color: current ? SettingsTheme.accent : (sizeMouse.containsMouse ? SettingsTheme.track : "transparent")

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.modelData.w + " × " + parent.modelData.h
                        color: parent.current ? SettingsTheme.accentText : SettingsTheme.text
                        font.pixelSize: 12
                    }
                    MouseArea {
                        id: sizeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const id = root.menuId;
                            root.closeMenu();
                            root.applySize(id, parent.modelData.w, parent.modelData.h);
                        }
                    }
                }
            }
        }
    }
}
