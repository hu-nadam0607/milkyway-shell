import QtQuick
import qs.components
import qs.core
import qs.services

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property var names: { const m = {}; for (const l of setup.all) m[l.v] = l.t; return m; }
    readonly property var layouts: setup.o.layouts || []
    visible: setup.ready
    spacing: 9

    InputSetup { id: setup; onFailed: pg.win.sys.say(Tr.t("Nem sikerült elmenteni")) }

    SetHead { bar: pg.bar; text: Tr.t("Billentyűzetkiosztás") }
    Repeater {
        model: pg.layouts
        SetRow {
            id: row
            required property string modelData
            required property int index
            bar: pg.bar; icon: "󰌌"; on: index === 0
            title: pg.names[modelData] || modelData
            sub: index === 0 ? Tr.t("Bejelentkezés után ez az aktív") : modelData
            PillButton { visible: row.index > 0; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: Tr.t("Legyen az első"); onClicked: setup.set("layouts", [row.modelData].concat(pg.layouts.filter(l => l !== row.modelData))) }
            PillButton { visible: pg.layouts.length > 1; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: "✕"; onClicked: setup.set("layouts", pg.layouts.filter(l => l !== row.modelData)) }
        }
    }
    SetFind {
        visible: pg.layouts.length < 4       // that is as many as the keyboard protocol can carry
        bar: pg.bar; icon: "󰐕"; hint: Tr.t("Másik kiosztás hozzáadása (nyelv neve)")
        find: q => {
            // The plain layout of a language before its variants, and names that start with it first
            const rank = l => (l.v.includes("(") ? 1 : 0) + (plain(l.t).startsWith(q) || l.v === q ? 0 : 2);
            return setup.all.filter(l => !pg.layouts.includes(l.v) && (plain(l.t).includes(q) || l.v.startsWith(q))).sort((a, b) => rank(a) - rank(b)).map(l => ({ v: l.v, t: l.t, s: l.v }));
        }
        onPicked: v => {
            if (!setup.o.switch) setup.set("switch", "grp:alt_shift_toggle");
            setup.set("layouts", pg.layouts.concat([v]));
            pg.win.refocus();
        }
    }
    SetFlow {
        visible: pg.layouts.length > 1
        bar: pg.bar; icon: "󰓡"; title: Tr.t("Váltás a kiosztások között"); value: setup.o.switch
        options: [{ v: "grp:alt_shift_toggle", t: "Alt + Shift" }, { v: "grp:ctrl_shift_toggle", t: "Ctrl + Shift" }, { v: "grp:shifts_toggle", t: Tr.t("Két Shift") }, { v: "grp:caps_toggle", t: "Caps Lock" }, { v: "", t: Tr.t("Nincs") }]
        onPicked: v => setup.set("switch", v)
    }

    SetHead { bar: pg.bar; text: Tr.t("Billentyűk") }
    SetSwitch { bar: pg.bar; store: setup; key: "numlock"; icon: "󰎠"; title: "Num Lock"; sub: Tr.t("Bejelentkezéskor kapcsoljon be") }
    SetSlider { bar: pg.bar; store: setup; key: "delay"; min: 150; max: 1000; step: 50; fmt: v => v + " ms"; icon: "󰔛"; title: Tr.t("Ismétlés kezdete"); sub: Tr.t("Ennyi ideig kell nyomva tartani") }
    SetSlider { bar: pg.bar; store: setup; key: "rate"; min: 5; max: 80; step: 1; fmt: v => v + "/s"; icon: "󰓅"; title: Tr.t("Ismétlés sebessége"); sub: Tr.t("Betű másodpercenként") }
}
