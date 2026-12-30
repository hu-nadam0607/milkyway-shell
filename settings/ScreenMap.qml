import QtQuick
import qs.core
import "screens.js" as Calc

// The screens as they stand on the desktop. Click to select one, drag to move it.
Rectangle {
    id: map
    property var bar
    property var list: []
    property string selected: ""
    signal chosen(string name)
    signal moved(string name, real x, real y)
    readonly property var on: list.filter(o => o.on)
    readonly property var area: {
        if (on.length === 0) return { x: 0, y: 0, w: 1920, h: 1080 };
        const b = on.map(Calc.box), x = Math.min(...b.map(r => r.x)), y = Math.min(...b.map(r => r.y));
        return { x: x, y: y, w: Math.max(...b.map(r => r.x + r.w)) - x, h: Math.max(...b.map(r => r.y + r.h)) - y };
    }
    property bool dragging: false
    // Stays put while something is being dragged, or it would run away under the pointer
    property real k: 0.1
    property real ox: 0
    property real oy: 0
    function fit() {
        if (dragging) return;
        const pad = on.length > 1 ? 46 : 20;
        k = Math.min((width - 2 * pad) / area.w, (height - 2 * pad) / area.h);
        ox = (width - area.w * k) / 2 - area.x * k;
        oy = (height - area.h * k) / 2 - area.y * k;
    }
    onAreaChanged: fit()
    onWidthChanged: fit()
    onHeightChanged: fit()
    onDraggingChanged: fit()
    Component.onCompleted: fit()

    height: on.length > 1 ? 220 : 150
    radius: 14; clip: true
    color: Theme.c("#10FFFFFF"); border.width: 1; border.color: Theme.c("#16FFFFFF")

    Repeater {
        model: map.on.map(o => o.name)       // names only, so that a tile lives on while its numbers change
        Rectangle {
            id: tile
            required property string modelData
            readonly property var o: map.on.find(s => s.name === modelData) || map.on[0]
            readonly property var b: o ? Calc.box(o) : ({ x: 0, y: 0, w: 100, h: 100 })
            readonly property bool sel: map.selected === modelData
            property real dx: 0
            property real dy: 0
            x: map.ox + b.x * map.k + dx + 1.5; y: map.oy + b.y * map.k + dy + 1.5
            z: ma.pressed ? 2 : (sel ? 1 : 0)
            width: b.w * map.k - 3; height: b.h * map.k - 3
            radius: 9
            border.width: sel ? 2 : 1
            border.color: map.bar.alphaColor(sel ? map.bar.accent2Color : map.bar.accentColor, sel ? 0.95 : 0.45)
            gradient: Gradient {
                GradientStop { position: 0; color: map.bar.alphaColor(map.bar.accentColor, tile.sel ? 0.42 : 0.16) }
                GradientStop { position: 1; color: map.bar.alphaColor(map.bar.accentColor, tile.sel ? 0.16 : 0.06) }
            }
            Behavior on x { enabled: !map.dragging && map.on.length > 1; NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
            Behavior on y { enabled: !map.dragging && map.on.length > 1; NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
            Column {
                anchors.centerIn: parent
                width: parent.width - 8
                Text {
                    font.family: Theme.fontText; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText
                    text: (map.on.length > 1 && tile.modelData === map.bar.output ? "✦ " : "") + tile.modelData
                    color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                }
                Text {
                    font.family: Theme.fontText; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    visible: tile.height > 44
                    text: { const m = tile.o ? tile.o.modes[tile.o.mode] : null; return m ? m.w + " × " + m.h : ""; }
                    color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText - 1
                }
            }
            MouseArea {
                id: ma
                property point from
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: map.on.length > 1 ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
                onPressed: m => { from = mapToItem(map, m.x, m.y); map.chosen(tile.modelData); }
                onPositionChanged: m => {
                    if (!pressed || map.on.length < 2) return;
                    const p = mapToItem(map, m.x, m.y);
                    if (!map.dragging && Math.hypot(p.x - from.x, p.y - from.y) < 5) return;
                    map.dragging = true;
                    tile.dx = p.x - from.x; tile.dy = p.y - from.y;
                }
                onReleased: {
                    if (!map.dragging) return;
                    const x = tile.b.x + tile.dx / map.k, y = tile.b.y + tile.dy / map.k;
                    tile.dx = 0; tile.dy = 0;
                    map.moved(tile.modelData, x, y);
                    map.dragging = false;
                }
                onCanceled: { tile.dx = 0; tile.dy = 0; map.dragging = false; }
            }
        }
    }
}
