.pragma library

// Grid layout for the control center.
//
// A layout is an array of {id, x, y, w, h} in grid cells. The same functions drive the real
// panel (ControlCenterLayer) and the editor on the settings page, so what you arrange there is
// exactly what the panel draws. Everything here is pure: functions return new arrays and never
// touch the ones they are given.

var GAP = 8;
// height of one grid row in the real panel
var ROW_H = 52;
// width of the panel's content area (420px capsule minus 12px margins on each side)
var PANEL_INNER = 396;
var MIN_COLS = 5;
var MAX_COLS = 9;
var DEFAULT_COLS = 7;
// the panel grows with its rows, so cap them to keep it on screen
var MAX_ROWS = 10;

// kind decides which sizes a control may take:
//   tile   - capsule with icon + text; 1 cell wide collapses to a circle
//   circle - icon button, always 1x1
//   slider - full-width style bar, one row high
//   list   - card that grows in both directions
var CATALOG = [
    {
        id: "wifi",
        label: "Wi-Fi",
        subtitle: "Connected",
        kind: "tile",
        glyph: "",
        active: true
    },
    {
        id: "bluetooth",
        label: "Bluetooth",
        subtitle: "On",
        kind: "tile",
        glyph: "",
        active: true
    },
    {
        id: "focus",
        label: "Focus",
        subtitle: "Off",
        kind: "tile",
        glyph: "",
        active: false
    },
    {
        id: "battery",
        label: "Battery",
        subtitle: "Balanced",
        kind: "tile",
        glyph: "",
        active: false
    },
    {
        id: "lock",
        label: "Lock",
        subtitle: "",
        kind: "circle",
        glyph: "",
        active: false
    },
    {
        id: "nightlight",
        label: "Night Light",
        subtitle: "",
        kind: "circle",
        glyph: "\uf185",
        active: true
    },
    {
        id: "sound",
        label: "Sound",
        subtitle: "",
        kind: "slider",
        glyph: "\u{F057E}",
        active: false
    },
    {
        id: "display",
        label: "Display",
        subtitle: "",
        kind: "slider",
        glyph: "\u{F00DF}",
        active: false
    },
    {
        id: "notifications",
        label: "Notifications",
        subtitle: "",
        kind: "list",
        glyph: "",
        active: false
    }
];

function info(id) {
    for (var i = 0; i < CATALOG.length; i++)
        if (CATALOG[i].id === id)
            return CATALOG[i];
    return null;
}

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

function clampCols(cols) {
    var n = Math.round(Number(cols));
    if (!isFinite(n))
        n = DEFAULT_COLS;
    return clamp(n, MIN_COLS, MAX_COLS);
}

// smallest / largest size a control may take with this many columns
function limits(id, cols) {
    var meta = info(id);
    var kind = meta ? meta.kind : "tile";
    switch (kind) {
    case "circle":
        return {
            minW: 1,
            maxW: 1,
            minH: 1,
            maxH: 1
        };
    case "slider":
        return {
            minW: 2,
            maxW: cols,
            minH: 1,
            maxH: 1
        };
    case "list":
        return {
            minW: Math.min(3, cols),
            maxW: cols,
            minH: 2,
            maxH: 6
        };
    }
    return {
        minW: 1,
        maxW: Math.min(4, cols),
        minH: 1,
        maxH: 1
    };
}

// size a control gets when it is added from the tray
function defaultSize(id, cols) {
    var lim = limits(id, cols);
    var meta = info(id);
    var kind = meta ? meta.kind : "tile";
    if (kind === "tile")
        return {
            w: clamp(3, lim.minW, lim.maxW),
            h: 1
        };
    if (kind === "list")
        return {
            w: lim.maxW,
            h: 3
        };
    return {
        w: lim.maxW,
        h: lim.minH
    };
}

// sizes offered in the right-click menu and stepped through with [ and ]
function sizes(id, cols) {
    var lim = limits(id, cols);
    var out = [];
    var meta = info(id);
    var kind = meta ? meta.kind : "tile";
    if (kind === "list") {
        var widths = lim.minW === lim.maxW ? [lim.maxW] : [lim.minW, lim.maxW];
        for (var h = lim.minH; h <= Math.min(lim.maxH, 5); h++)
            for (var k = 0; k < widths.length; k++)
                out.push({
                    w: widths[k],
                    h: h
                });
    } else {
        for (var w = lim.minW; w <= lim.maxW; w++)
            out.push({
                w: w,
                h: lim.minH
            });
    }
    return out;
}

// the layout a fresh install starts with (matches the original fixed panel)
function defaultLayout(cols) {
    cols = clampCols(cols);
    var first = Math.min(4, Math.floor((cols - 1) / 2));
    var second = Math.min(4, cols - 1 - first);
    var side = cols - 1;
    return [
        {
            id: "wifi",
            x: 0,
            y: 0,
            w: first,
            h: 1
        },
        {
            id: "focus",
            x: first,
            y: 0,
            w: second,
            h: 1
        },
        {
            id: "lock",
            x: side,
            y: 0,
            w: 1,
            h: 1
        },
        {
            id: "bluetooth",
            x: 0,
            y: 1,
            w: first,
            h: 1
        },
        {
            id: "battery",
            x: first,
            y: 1,
            w: second,
            h: 1
        },
        {
            id: "nightlight",
            x: side,
            y: 1,
            w: 1,
            h: 1
        },
        {
            id: "sound",
            x: 0,
            y: 2,
            w: cols,
            h: 1
        },
        {
            id: "display",
            x: 0,
            y: 3,
            w: cols,
            h: 1
        },
        {
            id: "notifications",
            x: 0,
            y: 4,
            w: cols,
            h: 3
        }
    ];
}

function clone(items) {
    var out = [];
    for (var i = 0; i < (items ? items.length : 0); i++)
        out.push({
            id: items[i].id,
            x: items[i].x,
            y: items[i].y,
            w: items[i].w,
            h: items[i].h
        });
    return out;
}

function byId(items, id) {
    for (var i = 0; i < (items ? items.length : 0); i++)
        if (items[i].id === id)
            return items[i];
    return null;
}

function overlaps(a, b) {
    return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
}

function rowsOf(items) {
    var rows = 0;
    for (var i = 0; i < (items ? items.length : 0); i++)
        rows = Math.max(rows, items[i].y + items[i].h);
    return rows;
}

function byPosition(a, b) {
    return a.y !== b.y ? a.y - b.y : a.x - b.x;
}

// Resolve any overlaps by sliding later items down, in reading order.
function settle(items) {
    var sorted = clone(items).sort(byPosition);
    var placed = [];
    for (var i = 0; i < sorted.length; i++) {
        var it = sorted[i];
        for (var guard = 0; guard < 200; guard++) {
            var hit = null;
            for (var j = 0; j < placed.length; j++) {
                if (overlaps(it, placed[j])) {
                    hit = placed[j];
                    break;
                }
            }
            if (!hit)
                break;
            it.y = hit.y + hit.h;
        }
        placed.push(it);
    }
    return placed;
}

// Repair a saved layout: unknown / duplicate ids dropped, sizes and positions clamped to the
// column count, overlaps resolved. When the column count changed (oldCols), a control that
// spanned the whole width keeps spanning it.
function sanitize(items, cols, oldCols) {
    cols = clampCols(cols);
    var out = [];
    var seen = {};
    var list = items ? items : [];
    for (var i = 0; i < list.length; i++) {
        var raw = list[i];
        if (!raw || !info(raw.id) || seen[raw.id])
            continue;
        seen[raw.id] = true;
        var lim = limits(raw.id, cols);
        var def = defaultSize(raw.id, cols);
        var w = Math.round(Number(raw.w));
        var h = Math.round(Number(raw.h));
        if (!isFinite(w))
            w = def.w;
        if (!isFinite(h))
            h = def.h;
        if (oldCols && Number(raw.w) >= oldCols)
            w = lim.maxW;
        w = clamp(w, lim.minW, lim.maxW);
        h = clamp(h, lim.minH, lim.maxH);
        var x = Math.round(Number(raw.x));
        var y = Math.round(Number(raw.y));
        out.push({
            id: raw.id,
            x: clamp(isFinite(x) ? x : 0, 0, cols - w),
            y: Math.max(0, isFinite(y) ? y : 0),
            w: w,
            h: h
        });
    }
    return settle(out);
}

// Move and/or resize one control. Whatever it lands on is pushed down out of the way (and
// whatever that lands on, in turn). Returns the new layout, or null if it would not fit.
function place(items, id, x, y, w, h, cols) {
    cols = clampCols(cols);
    var next = clone(items);
    var a = byId(next, id);
    if (!a)
        return null;
    var lim = limits(id, cols);
    a.w = clamp(Math.round(w), lim.minW, lim.maxW);
    a.h = clamp(Math.round(h), lim.minH, lim.maxH);
    a.x = clamp(Math.round(x), 0, cols - a.w);
    a.y = Math.max(0, Math.round(y));

    var queue = [a];
    for (var guard = 0; queue.length > 0 && guard < 4000; guard++) {
        var cur = queue.shift();
        for (var i = 0; i < next.length; i++) {
            var b = next[i];
            if (b === a || b === cur || !overlaps(cur, b))
                continue;
            b.y = cur.y + cur.h;
            queue.push(b);
        }
    }
    if (rowsOf(next) > MAX_ROWS)
        return null;
    return next;
}

function remove(items, id) {
    var out = [];
    for (var i = 0; i < (items ? items.length : 0); i++)
        if (items[i].id !== id)
            out.push(items[i]);
    return clone(out);
}

// Add a control in the first free spot that fits (reading order). Null if there is none.
function add(items, id, cols) {
    cols = clampCols(cols);
    if (!info(id) || byId(items, id))
        return null;
    var size = defaultSize(id, cols);
    var next = clone(items);
    for (var y = 0; y + size.h <= MAX_ROWS; y++) {
        for (var x = 0; x + size.w <= cols; x++) {
            var cand = {
                id: id,
                x: x,
                y: y,
                w: size.w,
                h: size.h
            };
            var free = true;
            for (var i = 0; i < next.length; i++) {
                if (overlaps(cand, next[i])) {
                    free = false;
                    break;
                }
            }
            if (free) {
                next.push(cand);
                return next;
            }
        }
    }
    return null;
}

// Close the gaps: every control floats up as far as it can.
function tidy(items) {
    var sorted = clone(items).sort(byPosition);
    var placed = [];
    for (var i = 0; i < sorted.length; i++) {
        var it = sorted[i];
        while (it.y > 0) {
            var probe = {
                x: it.x,
                y: it.y - 1,
                w: it.w,
                h: it.h
            };
            var blocked = false;
            for (var j = 0; j < placed.length; j++) {
                if (overlaps(probe, placed[j])) {
                    blocked = true;
                    break;
                }
            }
            if (blocked)
                break;
            it.y -= 1;
        }
        placed.push(it);
    }
    return placed;
}

// ids from the catalog that are not in this layout
function missing(items) {
    var out = [];
    for (var i = 0; i < CATALOG.length; i++)
        if (!byId(items, CATALOG[i].id))
            out.push(CATALOG[i].id);
    return out;
}

// next / previous size in the control's size list, ordered by area
function stepSize(items, id, cols, direction) {
    var cur = byId(items, id);
    if (!cur)
        return null;
    var list = sizes(id, clampCols(cols)).slice().sort(function (a, b) {
        return a.w * a.h - b.w * b.h || a.w - b.w;
    });
    var area = cur.w * cur.h;
    var pick = null;
    if (direction > 0) {
        for (var i = 0; i < list.length; i++)
            if (list[i].w * list[i].h > area || (list[i].w * list[i].h === area && list[i].w > cur.w)) {
                pick = list[i];
                break;
            }
    } else {
        for (var j = list.length - 1; j >= 0; j--)
            if (list[j].w * list[j].h < area || (list[j].w * list[j].h === area && list[j].w < cur.w)) {
                pick = list[j];
                break;
            }
    }
    return pick;
}

function cellSize(cols) {
    cols = clampCols(cols);
    return (PANEL_INNER - (cols - 1) * GAP) / cols;
}

// pixel height of the grid area for a layout (0 when it is empty)
function gridHeight(items) {
    var rows = rowsOf(items);
    return rows > 0 ? rows * ROW_H + (rows - 1) * GAP : 0;
}

// Pixel rectangle of one control inside a grid that is `width` px wide. Circles, and tiles
// one cell wide, are drawn as a round button centred in their cell.
function rect(item, cols, width) {
    cols = clampCols(cols);
    var cw = (width - (cols - 1) * GAP) / cols;
    var x = item.x * (cw + GAP);
    var y = item.y * (ROW_H + GAP);
    var w = item.w * cw + (item.w - 1) * GAP;
    var h = item.h * ROW_H + (item.h - 1) * GAP;
    var meta = info(item.id);
    var kind = meta ? meta.kind : "tile";
    if (kind === "circle" || (kind === "tile" && item.w === 1)) {
        var d = Math.min(w, h);
        return {
            x: x + (w - d) / 2,
            y: y + (h - d) / 2,
            w: d,
            h: d,
            round: true
        };
    }
    return {
        x: x,
        y: y,
        w: w,
        h: h,
        round: false
    };
}
