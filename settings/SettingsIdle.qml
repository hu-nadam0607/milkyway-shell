import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property var mins: v => v === 0 ? Tr.t("Soha") : Tr.f("%1 perc", v)
    spacing: 9

    SetSwitch { bar: pg.bar; key: "idleOn"; icon: "󰒲"; title: Tr.t("Tétlenségkezelés"); sub: Tr.t("Ha egy ideig nem nyúlsz a géphez"); on: val }

    SetHead { bar: pg.bar; text: Tr.t("Mi történjen, és mikor") }
    Column {
        width: parent.width
        spacing: 9
        opacity: Prefs.o.idleOn ? 1 : 0.5
        SetSlider { bar: pg.bar; key: "idleDim"; icon: "󰃞"; title: Tr.t("Elsötétítés"); sub: Tr.t("Az első mozdulatra visszavilágosodik"); max: 60; fmt: pg.mins }
        SetSlider { bar: pg.bar; key: "idleLock"; icon: "󰌾"; title: Tr.t("Zárolás"); sub: Tr.t("Utána a jelszavad kell"); max: 60; fmt: pg.mins }
        SetSlider { bar: pg.bar; key: "idleOff"; icon: "󰶐"; title: Tr.t("Kijelző kikapcsolása"); sub: Tr.t("Billentyűre vagy egérre visszakapcsol"); max: 60; fmt: pg.mins }
    }

    SetHead { bar: pg.bar; text: Tr.t("Mikor ne") }
    SetSwitch { bar: pg.bar; key: "idleMedia"; icon: "󰝚"; title: Tr.t("Film és zene közben"); sub: Tr.t("Amíg bármelyik lejátszó szól") }
    SetSwitch { bar: pg.bar; key: "idleFull"; icon: "󰊗"; title: Tr.t("Teljes képernyőnél és játékmódban"); sub: Tr.t("Játékvezérlőnél fontos, mert azt a rendszer nem látja mozdulatnak") }
}
