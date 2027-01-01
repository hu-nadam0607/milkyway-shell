import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core

// Emoji picker (Mod+S): arrows and Enter or a click put one on the clipboard, where the history (Mod+C) keeps it like anything else.
// Typing searches in Hungarian and English, Tab goes through the groups. The list is only in memory while the card is open.
DropCard {
    id: win
    signal done()
    readonly property int cell: 44
    readonly property int across: 13
    property var all: []                 // { c: emoji, g: group, n: name, w: words }
    property var last: []                // picked lately: the first row, as long as nothing is filtered
    property var grid: []                // what is showing, row by row
    property int col: 0
    property int group: -1
    readonly property var current: (grid[rows.selected] || [])[col] || null
    targetW: across * cell + 48
    WlrLayershell.namespace: "milkyway-emoji"
    onAppeared: field.grab()
    onDismissed: done()
    onBeside: done()

    readonly property var groups: [
        { g: -1, icon: "󰀻", name: Tr.t("All of them") }, { g: 0, icon: "󰇵", name: Tr.t("Smileys") }, { g: 1, icon: "󱠡", name: Tr.t("People and gestures") },
        { g: 3, icon: "󰏩", name: Tr.t("Animals and nature") }, { g: 4, icon: "󰉛", name: Tr.t("Food and drink") }, { g: 5, icon: "󰀝", name: Tr.t("Travel and places") },
        { g: 6, icon: "󰠆", name: Tr.t("Activities") }, { g: 7, icon: "󰌶", name: Tr.t("Objects") }, { g: 8, icon: "󰠱", name: Tr.t("Symbols") }, { g: 9, icon: "󰈻", name: Tr.t("Flags") }
    ]

    FileView {
        path: Qt.resolvedUrl("emoji.tsv")
        onLoaded: {
            const name = Tr.en ? 3 : 2;
            win.all = text().trim().split("\n").map(l => { const p = l.split("\t"); return { c: p[0], g: Number(p[1]), n: p[name], w: " " + p[4] }; });
            win.last = Prefs.o.emojiLast.split(" ").map(c => win.all.find(e => e.c === c)).filter(e => e);
            win.look();
        }
    }
    function look() {
        const words = Emoji.fold(field.text).split(/\s+/).filter(w => w !== "");
        let hits = win.group < 0 ? win.all : win.all.filter(e => e.g === win.group);
        if (words.length > 0) {
            // What is called that first, then beginnings of words, then what has it somewhere inside
            const starts = [], inside = [];
            for (const e of hits) {
                if (words.every(w => e.w.includes(" " + w))) starts.push(e);
                else if (words.every(w => e.w.includes(w))) inside.push(e);
            }
            // "rocket" is the rocket before it is the astronaut
            const typed = words.join(" "), rank = e => { const n = Emoji.fold(e.n); return n === typed ? 0 : n.startsWith(typed) ? 1 : 2; };
            const order = new Map(starts.map(e => [e, rank(e)]));
            hits = starts.sort((a, b) => order.get(a) - order.get(b)).concat(inside);
        }
        const out = words.length === 0 && win.group < 0 && win.last.length > 0 ? [win.last] : [];
        for (let i = 0; i < hits.length; i += win.across) out.push(hits.slice(i, i + win.across));
        win.grid = out;
        win.col = 0;
        rows.toStart();
    }
    function show(group) { win.group = group; win.look(); }
    function turn(by) { const n = win.groups.length; win.show(win.groups[(win.groups.findIndex(g => g.g === win.group) + by + n) % n].g); }
    function side(by) {
        const to = win.col + by;
        if (to >= 0 && to < (win.grid[rows.selected] || []).length) { win.col = to; return; }
        rows.move(by);
        win.col = by > 0 ? 0 : Math.max(0, (win.grid[rows.selected] || []).length - 1);
    }
    function down(by) { rows.move(by); win.fit(); }
    function fit() { win.col = Math.max(0, Math.min(win.col, (win.grid[rows.selected] || []).length - 1)); }
    function take(e) {
        if (!e) return;
        Quickshell.execDetached(["wl-copy", "--", e.c]);
        Prefs.o.emojiLast = [e.c].concat(win.last.map(x => x.c).filter(c => c !== e.c)).slice(0, win.across).join(" ");
        win.done();
    }

    Item {
        width: parent.width; height: 46
        DropCardHead { width: parent.width - 220; bar: win.bar; icon: "󰇵"; title: "Emoji"; text: Tr.t("Enter: to the clipboard, then Ctrl+V.") }
        SearchField {
            id: field
            width: 200; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            bar: win.bar; hint: Tr.t("Search")
            onEdited: { win.group = -1; win.look(); }
            input.Keys.onDownPressed: win.down(1)
            input.Keys.onUpPressed: win.down(-1)
            input.Keys.onLeftPressed: win.side(-1)
            input.Keys.onRightPressed: win.side(1)
            input.Keys.onTabPressed: win.turn(1)
            input.Keys.onBacktabPressed: win.turn(-1)
            onAccepted: win.take(win.current)
        }
    }
    Row {
        width: parent.width
        spacing: 6
        Repeater {
            model: win.groups
            Rectangle {
                id: tab
                required property var modelData
                readonly property bool on: win.group === modelData.g
                width: (win.across * win.cell - 54) / 10; height: 30; radius: 9
                color: on ? win.bar.alphaColor(win.bar.accentColor, 0.32) : (over.containsMouse ? Theme.c("#2AFFFFFF") : Theme.c("#12FFFFFF"))
                border.width: 1; border.color: on ? win.bar.alphaColor(win.bar.accentColor, 0.8) : Theme.c("#1AFFFFFF")
                Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: tab.modelData.icon; font.pixelSize: 17; color: tab.on ? Theme.c("#FFFFFF") : Theme.c("#C4D0DC") }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.show(tab.modelData.g) }
            }
        }
    }
    Item {
        width: parent.width; height: rows.most * win.cell - 2          // the same with few hits, so the card doesn't jump while typing
        RowList {
            id: rows
            width: parent.width
            count: win.grid.length
            rowH: win.cell - 2
            most: Math.max(3, Math.min(5, Math.floor((win.bar.scrH / 2 - 215) / win.cell)))      // less than half of the screen, whatever its size
            marked: false
            accent: win.bar.accentColor
            onSelectedChanged: win.fit()
            delegate: EmojiRow {
                required property int modelData
                card: win; list: rows
                index: rows.rowOf(modelData)
                width: rows.width; height: rows.rowH
                y: rows.yOf(index)
            }
        }
        Text {
            anchors.centerIn: parent
            visible: win.all.length > 0 && win.grid.length === 0
            font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: Theme.c("#9FB2C6")
            text: Tr.t("No results")
        }
    }
    Item {
        width: parent.width; height: 18
        Text {
            anchors.left: parent.left; anchors.right: where.left; anchors.rightMargin: 12
            font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: Theme.c("#FFFFFF")
            text: win.current ? win.current.n : ""; elide: Text.ElideRight
        }
        Text {
            id: where
            anchors.right: parent.right
            font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: Theme.c("#9FB2C6")
            text: win.last.length > 0 && win.grid[rows.selected] === win.last ? Tr.t("Picked lately") : win.groups.find(g => g.g === win.group).name
        }
    }
}
