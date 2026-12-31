import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetSwitch { bar: pg.bar; key: "clipOn"; icon: "󰆒"; title: Tr.t("Remember what you copy"); sub: Tr.t("Text and pictures, on this computer only; leaves out secrets of password managers"); on: val }
    SetChoice {
        visible: Prefs.o.clipOn; bar: pg.bar; key: "clipMax"; icon: "󰃢"; title: Tr.t("How many to keep"); sub: Tr.t("Older ones are deleted")
        options: [50, 100, 300].map(n => ({ v: n, t: String(n) }))
    }
}
