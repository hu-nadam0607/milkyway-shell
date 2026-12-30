import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetSwitch { bar: pg.bar; key: "clipOn"; icon: "󰆒"; title: Tr.t("Jegyezze meg, amit másolsz"); sub: Tr.t("Szöveg és kép, csak ezen a gépen; a jelszókezelők titkait kihagyja"); on: val }
    SetChoice { visible: Prefs.o.clipOn; bar: pg.bar; key: "clipMax"; icon: "󰃢"; title: Tr.t("Ennyit őrizzen meg"); sub: Tr.t("A régebbiek törlődnek"); options: [50, 100, 300].map(n => ({ v: n, t: String(n) })) }
}
