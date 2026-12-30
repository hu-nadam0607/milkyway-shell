import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetSwitch { bar: pg.bar; key: "dnd"; icon: "󰂛"; title: Tr.t("Do not disturb"); sub: Tr.t("Only urgent ones pop up; everything goes to the list"); on: val }
    SetSlider { bar: pg.bar; key: "notifSecs"; min: 2; max: 20; fmt: v => v + Tr.t(" s"); icon: "󰔛"; title: Tr.t("How long it shows"); sub: Tr.t("Afterwards it stays in the list") }
    SetSwitch { bar: pg.bar; key: "lockContent"; icon: "󰌾"; title: Tr.t("Content on the lock screen"); sub: Tr.t("When off, only the app's name is shown") }
    SetSwitch { bar: pg.bar; key: "notifTab"; icon: "󰍩"; title: Tr.t("Message tab"); sub: Tr.t("Shows on the right edge where notifications are") }
}
