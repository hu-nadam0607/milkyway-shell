import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    property var auto: []
    spacing: 9

    readonly property var script: ["python3", Quickshell.shellPath("scripts/programs.py")]
    function run(args) { if (action.running) return; action.command = script.concat(args); action.running = true; }
    Process { id: action; onExited: code => { if (code !== 0) pg.win.sys.say(Tr.t("Nem sikerült elmenteni")); reader.running = true; } }
    Process {
        id: reader
        command: pg.script.concat(["get"])
        running: true
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(this.text); pg.auto = d.auto; } catch (e) {} } }
    }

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
}
