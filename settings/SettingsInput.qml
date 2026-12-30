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
    readonly property var times: v => (v / 100).toFixed(1).replace(".", Tr.comma) + "×"
    readonly property var signed: v => (v > 0 ? "+" : "") + v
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

    SetHead { bar: pg.bar; text: Tr.t("Egér") }
    SetSlider { bar: pg.bar; store: setup; key: "speed"; min: -100; max: 100; step: 5; fmt: pg.signed; icon: "󰍽"; title: Tr.t("Mutató sebessége"); sub: Tr.t("0 a gyári érték") }
    SetSwitch { bar: pg.bar; store: setup; key: "flat"; invert: true; icon: "󰓅"; title: Tr.t("Gyorsítás"); sub: Tr.t("Gyors mozdulatra messzebb megy a mutató; játékhoz sokan kikapcsolják") }
    SetSlider { bar: pg.bar; store: setup; key: "scroll"; min: 25; max: 400; step: 25; fmt: pg.times; icon: "󰹹"; title: Tr.t("Görgetés sebessége") }
    SetSwitch { bar: pg.bar; store: setup; key: "natural"; icon: "󰹹"; title: Tr.t("Fordított görgetés"); sub: Tr.t("A tartalom mozog a görgővel, mint a telefonon") }
    SetSwitch { bar: pg.bar; store: setup; key: "left"; icon: "󰩂"; title: Tr.t("Balkezes egér"); sub: Tr.t("Felcseréli a két gombot") }

    SetHead { visible: pg.pad; bar: pg.bar; text: "Touchpad" }
    readonly property bool pad: Boolean(setup.o.touchpad)
    SetSlider { visible: pg.pad; bar: pg.bar; store: setup; key: "padSpeed"; min: -100; max: 100; step: 5; fmt: pg.signed; icon: "󰍽"; title: Tr.t("Mutató sebessége"); sub: Tr.t("0 a gyári érték") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "tap"; icon: "󰩂"; title: Tr.t("Koppintás kattintásként") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "padNatural"; icon: "󰹹"; title: Tr.t("Fordított görgetés"); sub: Tr.t("A tartalom mozog az ujjaddal, mint a telefonon") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "padTyping"; icon: "󰌌"; title: Tr.t("Szünet gépelés közben"); sub: Tr.t("A tenyered nem mozdítja el a mutatót") }

    SetHead { bar: pg.bar; text: Tr.t("Egér és ablakok") }
    SetSwitch { bar: pg.bar; store: setup; key: "follow"; icon: "󰖲"; title: Tr.t("Az az ablak aktív, amelyik fölött a mutató van"); sub: Tr.t("Kattintás nélkül vált") }
    SetSwitch { bar: pg.bar; store: setup; key: "warp"; icon: "󰓾"; title: Tr.t("A mutató az aktív ablakhoz ugrik"); sub: Tr.t("Billentyűs váltáskor") }
}
