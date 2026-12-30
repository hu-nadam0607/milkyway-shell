import QtQuick
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property real half: (width - 9) / 2
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("Csukva") }
    Grid {
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "clockDate", i: "󰃭", t: Tr.t("Dátum"), d: Tr.t("Az óra mellett") },
                { k: "barTitle", i: "󰖯", t: Tr.t("Ablak címe"), d: Tr.t("Az Island kapszulájában") },
                { k: "viz", i: "󰺢", t: Tr.t("Hangjelző"), d: Tr.t("Mozgó sávok zene közben") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Kinyitva") }
    SetSwitch { bar: pg.bar; key: "islandHover"; icon: "󰇀"; title: Tr.t("Nyitás egérre"); sub: Tr.t("Kikapcsolva kattintásra nyílik") }
    Item {
        width: parent.width; height: 92
        SetRow { height: 92; bar: pg.bar; planetTop: true; icon: "󰕮"; title: Tr.t("Melyik füllel nyíljon"); sub: Tr.t("Okos: zene közben Média, máskor Dashboard") }
        Row {
            x: 56; y: 54; spacing: 7
            Repeater {
                model: [{ v: -1, t: Tr.t("Utolsó") }, { v: 9, t: Tr.t("Okos") }, { v: 0, t: "Dashboard" }, { v: 1, t: Tr.t("Média") }, { v: 2, t: Tr.t("Teljesítmény") }, { v: 3, t: Tr.t("Időjárás") }]
                PillButton { required property var modelData; bar: pg.bar; text: modelData.t; lit: Prefs.o.islandTab === modelData.v; onClicked: Prefs.o.islandTab = modelData.v }
            }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Rövid jelzések") }
    SetSwitch { bar: pg.bar; key: "osd"; icon: "󰕾"; title: Tr.t("Hangerősáv az Islandben"); sub: Tr.t("Hangerő-változáskor jelenik meg") }
    SetSlider { visible: Prefs.o.osd; bar: pg.bar; key: "osdMs"; min: 600; max: 5000; step: 200; fmt: v => (v / 1000).toFixed(1).replace(".", Tr.comma) + Tr.t(" mp"); icon: "󰔛"; title: Tr.t("Meddig látszik"); sub: Tr.t("Az utolsó változás után") }
    SetSwitch { bar: pg.bar; key: "hintKeys"; icon: "󰪛"; title: "Caps Lock, Num Lock"; sub: Tr.t("Be- és kikapcsoláskor; a listába nem kerül be") }
    SetSwitch { bar: pg.bar; key: "hintAudio"; icon: "󰓃"; title: Tr.t("Hangeszköz váltása"); sub: Tr.t("Melyik hangszóró vagy mikrofon lett aktív") }
}
