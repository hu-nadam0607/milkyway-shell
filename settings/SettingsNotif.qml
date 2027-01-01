import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetSwitch {
        bar: pg.bar; key: "dnd"; icon: "󰂛"; title: Tr.t("Do not disturb"); on: val
        sub: Dnd.end !== "" ? Tr.t("On, ") + Tr.f("turns off at %1", Dnd.end) : Tr.t("Only urgent ones pop up; everything goes to the list") + (Dnd.start !== "" ? "  •  " + Tr.f("turns on at %1", Dnd.start) : "")
    }
    SetTimes { bar: pg.bar; name: "dnd"; icons: ["󰂛", "󰂚"] }
    SetSlider { bar: pg.bar; key: "notifSecs"; min: 2; max: 20; fmt: v => v + Tr.t(" s"); icon: "󰔛"; title: Tr.t("How long it shows"); sub: Tr.t("Afterwards it stays in the list") }
    SetSwitch { bar: pg.bar; key: "notifSound"; icon: "󰎈"; title: Tr.t("Sound"); sub: Tr.t("One short sound for all of them; silent under Do not disturb") }
    SetSlider {
        visible: Prefs.o.notifSound; bar: pg.bar; key: "notifLoud"; min: 10; max: 100; step: 5; icon: "󰕾"
        title: Tr.t("Loudness of the sound"); sub: Tr.t("Plays when you let go")
        property bool live: false
        Component.onCompleted: live = true
        onValChanged: if (live) sample.restart()
        Timer { id: sample; interval: 250; onTriggered: Chime.ring() }
    }
    SetSwitch { bar: pg.bar; key: "notifGroup"; icon: "󰌨"; title: Tr.t("One pile per program"); sub: Tr.t("In the panel; a click opens it") }
    SetSwitch { bar: pg.bar; key: "lockContent"; icon: "󰌾"; title: Tr.t("Content on the lock screen"); sub: Tr.t("When off, only the app's name is shown") }
}
