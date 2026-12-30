import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core

// Every shortcut (Mod+F1), read from Niri's configuration each time, so it is never out of date
DropCard {
    id: win
    signal done()
    property var groups: []
    targetW: Math.min(1120, bar.scrW - 80)
    WlrLayershell.namespace: "milkyway-shortcuts"
    onAppeared: field.grab()
    onDismissed: done()
    onConfirmed: done()
    onBeside: done()

    readonly property var icons: ({ shell: "󰀻", windows: "󰖲", workspaces: "󰍹", apps: "󰑣", media: "󰝚" })
    readonly property var columns: [["shell"], ["windows"], ["workspaces", "apps", "media"]]
    readonly property string q: field.text.trim().toLowerCase()
    function rowsOf(id) {
        const g = win.groups.find(g => g.id === id);
        return !g ? [] : win.q === "" || g.name.toLowerCase().includes(win.q) ? g.rows : g.rows.filter(r => r.d.toLowerCase().includes(win.q) || r.k.join(" ").toLowerCase().includes(win.q));
    }
    Process {
        command: ["python3", Quickshell.shellPath("scripts/shortcuts.py")]
        running: true
        stdout: StdioCollector { onStreamFinished: { try { win.groups = JSON.parse(this.text); } catch (e) {} } }
    }

    Item {
        width: parent.width; height: 46
        DropCardHead { width: parent.width - 280; bar: win.bar; icon: "󰌌"; title: Tr.t("Gyorsbillentyűk"); text: Tr.t("A Mod a Windows billentyű.") }
        SearchField { id: field; width: 260; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; bar: win.bar; hint: Tr.t("Keresés"); onAccepted: win.done() }
    }
    Flickable {
        width: parent.width
        height: Math.min(cols.height, win.bar.scrH - win.bar.barH - 150)
        contentHeight: cols.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Row {
            id: cols
            width: parent.width
            spacing: 12
            Repeater {
                model: win.columns
                Column {
                    id: col
                    required property var modelData
                    width: (cols.width - 24) / 3
                    spacing: 12
                    Repeater {
                        model: col.modelData.map(id => ({ icon: win.icons[id], name: (win.groups.find(g => g.id === id) || {}).name || "", rows: win.rowsOf(id) })).filter(g => g.rows.length > 0)
                        KeyCard { width: col.width; bar: win.bar; gap: 5; txt: ({ left: Tr.t("bal egér"), right: Tr.t("jobb egér") }) }
                    }
                }
            }
        }
    }
}
