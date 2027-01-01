import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property var mins: v => v === 0 ? Tr.t("Never") : Tr.f("%1 min", v)
    spacing: 9

    SetSwitch { bar: pg.bar; key: "idleOn"; icon: "󰒲"; title: Tr.t("When idle"); on: val
                sub: Awake.on ? Tr.t("Waits, as Keep awake is on") : Tr.t("When you leave the computer alone for a while") }

    SetHead { bar: pg.bar; text: Tr.t("What happens, and when") }
    Column {
        width: parent.width
        spacing: 9
        opacity: Prefs.o.idleOn ? 1 : 0.5
        SetSlider { bar: pg.bar; key: "idleDim"; icon: "󰃞"; title: Tr.t("Dim"); sub: Tr.t("Lights up again at the first movement"); max: 60; fmt: pg.mins }
        SetSlider { bar: pg.bar; key: "idleLock"; icon: "󰌾"; title: Tr.t("Lock"); sub: Tr.t("Your password is needed afterwards"); max: 60; fmt: pg.mins }
        SetSlider { bar: pg.bar; key: "idleOff"; icon: "󰶐"; title: Tr.t("Turn the screen off"); sub: Tr.t("A key or the mouse turns it on again"); max: 60; fmt: pg.mins }
        SetSlider { visible: Battery.there; bar: pg.bar; key: "idleSleep"; icon: "󰒲"; title: Tr.t("Sleep on battery"); sub: Tr.t("Never while the charger is connected"); max: 120; step: 5; fmt: pg.mins }
    }

    SetHead { bar: pg.bar; text: Tr.t("When not to") }
    SetSwitch { bar: pg.bar; key: "idleMedia"; icon: "󰝚"; title: Tr.t("During films and music"); sub: Tr.t("While any player is playing") }
    SetSwitch { bar: pg.bar; key: "idleFull"; icon: "󰊗"; title: Tr.t("In full screen and game mode"); sub: Tr.t("Matters with a game controller, which doesn't count as input") }

    SetHead { bar: pg.bar; text: Tr.t("Sleep") }
    SetSwitch { bar: pg.bar; key: "sleepLock"; icon: "󰤄"; title: Tr.t("Lock before sleep"); sub: Tr.t("However it is sent to sleep: from the menu, by the lid or by a command") }
}
