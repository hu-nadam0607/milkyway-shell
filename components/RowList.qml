import QtQuick
import qs.core

// A list with a selection that scrolls by whole rows. The delegate places itself:
//   required property int modelData; index: list.rowOf(modelData); width: list.width; y: list.yOf(index)
// A few rows are enough for any number of entries: one that leaves at the top comes back at the bottom.
// Nothing is created while scrolling. (A ListView did this too, but now and then it took Qt down with it.)
Item {
    id: rl
    property int count: 0
    property int most: 8                 // rows to show at once
    property real rowH: 36
    property bool marked: true           // draws the marker of the selected row itself
    property bool live: true             // may it animate?
    property color accent: Theme.accent
    property int selected: 0
    property alias delegate: rows.delegate

    readonly property real step: rowH + 2
    readonly property int shown: Math.min(rl.most, rl.count)
    property int firstRow: 0             // the topmost one showing
    property real pos: 0                 // how far the list is scrolled, in pixels
    height: Math.max(0, rl.shown * rl.step - 2)

    readonly property int _base: Math.floor(rl.pos / rl.step)
    function rowOf(n) { return rl._base + (((n - rl._base) % rows.count) + rows.count) % rows.count; }
    function yOf(index) { return index * rl.step - rl.pos; }

    function toStart() { glide.stop(); rl.selected = 0; rl.firstRow = 0; rl.pos = 0; }
    // The entries changed: stay where we are, as far as that still exists
    function stay() {
        glide.stop();
        rl.selected = Math.max(0, Math.min(rl.selected, rl.count - 1));
        rl.firstRow = Math.max(0, Math.min(rl.firstRow, rl.count - rl.shown));
        rl.pos = rl.firstRow * rl.step;
    }
    function scrollTo(row) {
        const t = Math.max(0, Math.min(rl.count - rl.shown, row));
        if (t === rl.firstRow) return;
        rl.firstRow = t;
        glide.restart();
    }
    function move(by) {
        if (rl.count === 0) return;
        const i = (rl.selected + by + rl.count) % rl.count;
        rl.selected = i;
        if (i < rl.firstRow) rl.scrollTo(i); else if (i >= rl.firstRow + rl.shown) rl.scrollTo(i - rl.shown + 1);
    }
    NumberAnimation { id: glide; target: rl; property: "pos"; to: rl.firstRow * rl.step; duration: Theme.ms(230); easing.type: Easing.OutQuint }

    // One notch is two rows; touchpads send smaller bits that add up
    WheelHandler {
        property real rest: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
            rest += e.angleDelta.y / 60;
            const rows = Math.trunc(rest), was = rl.firstRow;
            if (rows === 0) return;
            rest -= rows;
            rl.scrollTo(rl.firstRow - rows);
            // The selection stays under the pointer
            const row = Math.floor(point.position.y / rl.step);
            rl.selected = row >= 0 && row < rl.shown ? rl.firstRow + row : rl.selected + rl.firstRow - was;
        }
    }

    // Rows slide under a resting pointer while scrolling or unfolding; only one that really moved, on the screen, may select
    property var lastPointer: null
    function pointAt(index, x, y) {
        const was = rl.lastPointer, now = rl.mapToItem(null, x, y);
        rl.lastPointer = now;
        if (!was || (Math.abs(now.x - was.x) < 1 && Math.abs(now.y - was.y) < 1)) return false;
        rl.selected = index;
        return true;
    }

    Item {
        anchors.fill: parent
        clip: true
        // A single marker that glides to the next row
        Rectangle {
            property real at: rl.selected * rl.step
            Behavior on at { enabled: rl.live; NumberAnimation { duration: Theme.ms(210); easing.type: Easing.OutQuint } }
            width: parent.width; height: rl.rowH
            y: at - rl.pos
            radius: 10
            color: Qt.rgba(rl.accent.r, rl.accent.g, rl.accent.b, 0.22)
            visible: rl.marked && rl.count > 0
            Behavior on height { enabled: rl.live; NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } }
            Rectangle {
                width: 3; height: parent.height - 18; radius: 1.5
                x: 3; anchors.verticalCenter: parent.verticalCenter
                color: rl.accent
            }
        }
        Repeater { id: rows; model: rl.most + 2 }
    }

    // Where we are in the list
    Rectangle {
        readonly property real part: rl.shown / Math.max(1, rl.count)
        visible: part < 1
        x: parent.width + 3
        width: 3; radius: 1.5
        height: Math.max(24, parent.height * part)
        y: (parent.height - height) * rl.pos / Math.max(1, (rl.count - rl.shown) * rl.step)
        color: Qt.rgba(rl.accent.r, rl.accent.g, rl.accent.b, 0.55)
    }
}
