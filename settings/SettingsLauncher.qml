import QtQuick
import Quickshell
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetSwitch { bar: pg.bar; key: "learn"; icon: "󰧑"; title: Tr.t("Often used ones first"); sub: Tr.t("Counts what you start from the launcher, on this computer only") }
    SetRow {
        visible: Launches.known > 0
        bar: pg.bar; icon: "󰃢"; title: Tr.t("What it has learned"); sub: Tr.f("%1 programs", Launches.known)
        PillButton { bar: pg.bar; text: Tr.t("Forget it all"); onClicked: Launches.forget() }
    }
    SetHead { bar: pg.bar; text: Tr.t("Pinned to the top") }
    Repeater {
        model: Launches.pins
        SetRow {
            id: row
            required property string modelData
            required property int index
            readonly property var app: DesktopEntries.byId(modelData)
            bar: pg.bar; icon: "󰐃"; title: app ? app.name : modelData; sub: app ? app.genericName || app.comment || "" : Tr.t("Not installed any more")
            PillButton { visible: row.index > 0; bar: pg.bar; text: "↑"; onClicked: Launches.up(row.modelData) }
            PillButton { bar: pg.bar; text: "✕"; onClicked: Launches.pin(row.modelData) }
        }
    }
    SetFind {
        bar: pg.bar; icon: "󰐕"; hint: Tr.t("Pin another program")
        find: q => DesktopEntries.applications.values.filter(a => !a.noDisplay && plain(a.name || "").includes(q) && !Launches.pinned(a.id)).map(a => ({ v: a.id, t: a.name, s: a.comment || a.genericName }))
        onPicked: v => { Launches.pin(v); pg.win.refocus(); }
    }
    Text {
        font.family: Theme.fontText; width: parent.width; wrapMode: Text.WordWrap; color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText
        text: Tr.t("In the launcher itself: the right mouse button on a program, or Ctrl+P.")
    }
}
