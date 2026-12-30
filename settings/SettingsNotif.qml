import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetSwitch { bar: pg.bar; key: "dnd"; icon: "󰂛"; title: Tr.t("Ne zavarjanak"); sub: Tr.t("Nem ugrik fel semmi, csak a sürgős; a listába minden bekerül"); on: val }
    SetSlider { bar: pg.bar; key: "notifSecs"; min: 2; max: 20; fmt: v => v + Tr.t(" mp"); icon: "󰔛"; title: Tr.t("Meddig látszik"); sub: Tr.t("Utána a listában marad") }
    SetSwitch { bar: pg.bar; key: "lockContent"; icon: "󰌾"; title: Tr.t("Tartalom a képernyőzáron"); sub: Tr.t("Kikapcsolva csak az alkalmazás neve látszik") }
    SetSwitch { bar: pg.bar; key: "notifTab"; icon: "󰍩"; title: Tr.t("Üzenet fül"); sub: Tr.t("Mutatja a jobb szélen, hol az értesítés") }
}
