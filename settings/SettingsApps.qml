import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    property var defaults: []
    property string unfolded: ""
    readonly property var kinds: ({
        web: ["󰖟", Tr.t("Böngésző")], files: ["󰉋", Tr.t("Fájlkezelő")], mail: ["󰇮", Tr.t("Levelező")], text: ["󰈙", Tr.t("Szövegszerkesztő")],
        image: ["󰋩", Tr.t("Képnézegető")], video: ["󰕧", Tr.t("Videólejátszó")], audio: ["󰝚", Tr.t("Zenelejátszó")], pdf: ["󰈦", Tr.t("PDF-olvasó")]
    })
    spacing: 9

    readonly property var script: ["python3", Quickshell.shellPath("scripts/programs.py")]
    function run(args) { if (action.running) return; action.command = script.concat(args); action.running = true; }
    Process { id: action; onExited: code => { if (code !== 0) pg.win.sys.say(Tr.t("Nem sikerült elmenteni")); reader.running = true; } }
    Process {
        id: reader
        command: pg.script.concat(["get"])
        running: true
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(this.text); pg.defaults = d.defaults; } catch (e) {} } }
    }

    Repeater {
        model: Object.keys(pg.kinds)
        SetPick {
            required property string modelData
            readonly property var d: pg.defaults.find(x => x.kind === modelData) || ({ now: "", name: "", apps: [] })
            bar: pg.bar; icon: pg.kinds[modelData][0]; title: pg.kinds[modelData][1]
            sub: !d.name ? Tr.t("Nincs beállítva") : d.mixed ? Tr.f("%1, de néhány fájltípust más nyit meg", d.name) : d.name
            options: d.apps; value: d.now
            unfolded: pg.unfolded === modelData
            onToggled: pg.unfolded = unfolded ? "" : modelData
            onPicked: v => { pg.run(["default", modelData, v]); pg.unfolded = ""; }
        }
    }
}
