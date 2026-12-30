import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    property var found: []
    spacing: 9
    Process {
        command: ["python3", Quickshell.shellPath("scripts/updates.py"), "--list"]
        running: true
        stdout: StdioCollector { onStreamFinished: { try { pg.found = JSON.parse(this.text).sources; } catch (e) {} } }
    }

    SetSwitch { bar: pg.bar; key: "updOn"; icon: "󰚰"; title: Tr.t("Frissítések figyelése"); sub: Tr.t("Ikon a tálcán, telepíteni te telepítesz") }
    SetChoice {
        bar: pg.bar; key: "updHours"; icon: "󰥔"; title: Tr.t("Milyen gyakran"); sub: Tr.t("Bejelentkezés után fél perccel is megnézi")
        options: [1, 3, 6, 24].map(h => ({ v: h, t: Tr.f("%1 óra", h) }))
    }
    SetHead { bar: pg.bar; text: Tr.t("Ezeket nézi") }
    Repeater {
        model: pg.found
        SetRow {
            id: row
            required property var modelData
            readonly property var skipped: Prefs.o.updSkip.split(",").filter(x => x)
            function flip() { Prefs.o.updSkip = (on ? skipped.concat([modelData.id]) : skipped.filter(x => x !== modelData.id)).join(","); }
            bar: pg.bar; icon: "󰏖"; title: modelData.name; sub: modelData.cmd
            on: !skipped.includes(modelData.id); clickable: true
            onClicked: flip()
            Toggle { anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; on: row.on; onToggled: row.flip() }
        }
    }
}
