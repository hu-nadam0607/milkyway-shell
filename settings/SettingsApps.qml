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
    property var auto: []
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
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(this.text); pg.defaults = d.defaults; pg.auto = d.auto; } catch (e) {} } }
    }

    SetHead { bar: pg.bar; text: Tr.t("Mi nyissa meg") }
    Repeater {
        model: Object.keys(pg.kinds)
        SetPick {
            required property string modelData
            readonly property var d: pg.defaults.find(x => x.kind === modelData) || ({ now: "", name: "", apps: [] })
            bar: pg.bar; icon: pg.kinds[modelData][0]; title: pg.kinds[modelData][1]
            sub: d.name || Tr.t("Nincs beállítva")
            options: d.apps; value: d.now
            unfolded: pg.unfolded === modelData
            onToggled: pg.unfolded = unfolded ? "" : modelData
            onPicked: v => { pg.run(["default", modelData, v]); pg.unfolded = ""; }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Induljon el bejelentkezéskor") }
    Repeater {
        model: pg.auto
        SetRow {
            id: row
            required property var modelData
            function flip() { pg.run(["auto", modelData.id, modelData.on ? "off" : "on"]); }
            bar: pg.bar; icon: "󰑣"; title: modelData.name; sub: modelData.note
            on: modelData.on; clickable: true
            onClicked: flip()
            PillButton { visible: row.modelData.ours; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: "✕"; onClicked: pg.run(["remove", row.modelData.id]) }
            Toggle { anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; on: row.modelData.on; onToggled: row.flip() }
        }
    }
    SetFind {
        bar: pg.bar; icon: "󰐕"; hint: Tr.t("Másik program hozzáadása")
        find: q => DesktopEntries.applications.values.filter(a => !a.noDisplay && plain(a.name || "").includes(q) && !pg.auto.some(x => x.id === a.id + ".desktop")).map(a => ({ v: a.id + ".desktop", t: a.name, s: a.comment || a.genericName }))
        onPicked: v => { pg.run(["add", v]); pg.win.refocus(); }
    }

    SetHead { bar: pg.bar; text: Tr.t("Vágólap (Mod+C)") }
    SetSwitch { bar: pg.bar; key: "clipOn"; icon: "󰆒"; title: Tr.t("Jegyezze meg, amit másolsz"); sub: Tr.t("Szöveg és kép, csak ezen a gépen; a jelszókezelők titkait kihagyja"); on: val }
    SetChoice { visible: Prefs.o.clipOn; bar: pg.bar; key: "clipMax"; icon: "󰃢"; title: Tr.t("Ennyit őrizzen meg"); sub: Tr.t("A régebbiek törlődnek"); options: [50, 100, 300].map(n => ({ v: n, t: String(n) })) }
}
