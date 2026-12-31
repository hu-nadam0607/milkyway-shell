import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core
import qs.emoji

// Clipboard history (Mod+C): Enter puts an entry back on the clipboard, Delete forgets it, typing searches
DropCard {
    id: win
    signal done()
    property var items: []               // { id, text, image }, for an emoji also { name, find }; the newest first
    property var hits: []
    property var thumbs: ({})            // id -> file
    property bool loaded: false
    targetW: 620
    WlrLayershell.namespace: "milkyway-clipboard"
    onAppeared: field.grab()
    onDismissed: done()
    onBeside: done()

    readonly property var script: ["python3", Quickshell.shellPath("scripts/clipboard.py")]
    function look(keep) {
        const q = field.text.trim().toLowerCase();
        win.hits = q === "" ? win.items : win.items.filter(i => i.text.toLowerCase().includes(q) || (i.find && i.find.includes(Emoji.fold(q))));
        if (keep) rows.stay(); else rows.toStart();
    }
    function take(item) {
        if (!item) return;
        Quickshell.execDetached(win.script.concat(["copy", item.id]));
        win.done();
    }
    function forget(item) {
        if (!item) return;
        Quickshell.execDetached(win.script.concat(["delete", item.id]));
        win.items = win.items.filter(i => i.id !== item.id);
        win.look(true);
    }
    // The list comes first, then the small pictures one by one
    Process {
        command: win.script.concat(["list"])
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line);
                    if (d.items) { win.items = d.items; win.look(false); win.loaded = true; }
                    else win.thumbs = Object.assign({}, win.thumbs, d.thumb);
                } catch (e) {}
            }
        }
    }

    DropCardHead {
        bar: win.bar; icon: "󰆒"; title: Tr.t("Clipboard")
        text: !Prefs.o.clipOn ? Tr.t("What you copy isn't being remembered now (Settings, Programs, Clipboard).") : Tr.t("Enter: back on the clipboard, then Ctrl+V. Delete: forgets it.")
    }
    SearchField {
        id: field
        width: parent.width
        bar: win.bar; hint: Tr.t("Search")
        onEdited: win.look(false)
        input.Keys.onDownPressed: rows.move(1)
        input.Keys.onUpPressed: rows.move(-1)
        input.Keys.onDeletePressed: win.forget(win.hits[rows.selected])
        onAccepted: win.take(win.hits[rows.selected])
    }
    RowList {
        id: rows
        width: parent.width
        count: win.hits.length
        rowH: 46; most: 8
        accent: win.bar.accentColor
        delegate: ClipRow {
            required property int modelData
            card: win; list: rows
            index: rows.rowOf(modelData)
            width: rows.width
            y: rows.yOf(index)
        }
    }
    Text {
        visible: win.loaded && win.hits.length === 0
        font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: Theme.c("#9FB2C6")
        text: win.items.length === 0 ? Tr.t("Still empty.") : Tr.t("No results")
    }
    Row {
        visible: win.items.length > 0
        anchors.right: parent.right
        spacing: 8
        PillButton {
            id: wipe
            property bool sure: false
            bar: win.bar; lit: sure
            text: sure ? Tr.t("Really all of them?") : Tr.t("Clear all")
            onClicked: {
                if (!sure) { sure = true; calm.restart(); return; }
                Quickshell.execDetached(win.script.concat(["wipe"]));
                win.items = [];
                win.look(false);
            }
            Timer { id: calm; interval: 3000; onTriggered: wipe.sure = false }
        }
    }
}
