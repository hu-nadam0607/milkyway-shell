import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("Felugró értesítések") }
    SetSwitch { bar: pg.bar; key: "dnd"; icon: "󰂛"; title: Tr.t("Ne zavarjanak"); sub: Tr.t("Nem ugrik fel semmi, csak a sürgős; a listába minden bekerül"); on: val }
    SetSlider { bar: pg.bar; key: "notifSecs"; min: 2; max: 20; fmt: v => v + Tr.t(" mp"); icon: "󰔛"; title: Tr.t("Meddig látszik"); sub: Tr.t("Utána a listában marad") }
    SetSwitch { bar: pg.bar; key: "lockContent"; icon: "󰌾"; title: Tr.t("Tartalom a képernyőzáron"); sub: Tr.t("Kikapcsolva csak az alkalmazás neve látszik") }

    SetHead { bar: pg.bar; text: Tr.t("Hangerő kijelzése") }
    SetSwitch { bar: pg.bar; key: "osd"; icon: "󰕾"; title: Tr.t("Hangerősáv az Islandben"); sub: Tr.t("Hangerő-változáskor jelenik meg") }
    SetSlider { visible: Prefs.o.osd; bar: pg.bar; key: "osdMs"; min: 600; max: 5000; step: 200; fmt: v => (v / 1000).toFixed(1).replace(".", Tr.comma) + Tr.t(" mp"); icon: "󰔛"; title: Tr.t("Meddig látszik"); sub: Tr.t("Az utolsó változás után") }

    SetHead { bar: pg.bar; text: Tr.t("Rövid jelzések az Islandben") }
    SetSwitch { bar: pg.bar; key: "hintKeys"; icon: "󰪛"; title: "Caps Lock, Num Lock"; sub: Tr.t("Be- és kikapcsoláskor; a listába nem kerül be") }
    SetSwitch { bar: pg.bar; key: "hintAudio"; icon: "󰓃"; title: Tr.t("Hangeszköz váltása"); sub: Tr.t("Melyik hangszóró vagy mikrofon lett aktív") }
}
