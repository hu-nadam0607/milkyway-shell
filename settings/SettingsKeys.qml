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

    InputSetup { id: setup; onFailed: pg.win.sys.say(Tr.t("Could not be saved")) }

    SetHead { bar: pg.bar; text: Tr.t("Keyboard layout") }
    Repeater {
        model: pg.layouts
        SetRow {
            id: row
            required property string modelData
            required property int index
            bar: pg.bar; icon: "󰌌"; on: index === 0
            title: pg.names[modelData] || modelData
            sub: index === 0 ? Tr.t("In use after logging in") : modelData
            PillButton {
                visible: row.index > 0; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: Tr.t("Make it the first")
                onClicked: setup.set("layouts", [row.modelData].concat(pg.layouts.filter(l => l !== row.modelData)))
            }
            PillButton {
                visible: pg.layouts.length > 1; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: "✕"
                onClicked: setup.set("layouts", pg.layouts.filter(l => l !== row.modelData))
            }
        }
    }
    SetFind {
        visible: pg.layouts.length < 4       // that is as many as the keyboard protocol can carry
        bar: pg.bar; icon: "󰐕"; hint: Tr.t("Add another layout (name of the language)")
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
        bar: pg.bar; icon: "󰓡"; title: Tr.t("Switching between layouts"); value: setup.o.switch
        options: [{ v: "grp:alt_shift_toggle", t: "Alt + Shift" }, { v: "grp:ctrl_shift_toggle", t: "Ctrl + Shift" }, { v: "grp:shifts_toggle", t: Tr.t("Both Shifts") }, { v: "grp:caps_toggle", t: "Caps Lock" }, { v: "", t: Tr.t("None") }]
        onPicked: v => setup.set("switch", v)
    }

    SetHead { bar: pg.bar; text: Tr.t("Keys") }
    SetSwitch { bar: pg.bar; store: setup; key: "numlock"; icon: "󰎠"; title: "Num Lock"; sub: Tr.t("Turn on at login") }
    SetSlider { bar: pg.bar; store: setup; key: "delay"; min: 150; max: 1000; step: 50; fmt: v => v + " ms"; icon: "󰔛"; title: Tr.t("Repeat starts after"); sub: Tr.t("How long a key has to be held") }
    SetSlider { bar: pg.bar; store: setup; key: "rate"; min: 5; max: 80; step: 1; fmt: v => v + "/s"; icon: "󰓅"; title: Tr.t("Repeat rate"); sub: Tr.t("Letters per second") }
}
