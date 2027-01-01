import QtQuick
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property real half: (width - 9) / 2
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("Closed") }
    Grid {
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "barTitle", i: "󰖯", t: Tr.t("Window title"), d: Tr.t("Inside the Island capsule") },
                { k: "viz", i: "󰺢", t: Tr.t("Sound bars"), d: Tr.t("Moving bars while music plays") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }

    SetSwitch { bar: pg.bar; key: "privacy"; icon: "󰒃"; title: Tr.t("Who is listening or watching"); sub: Tr.t("Dots while a program uses the microphone, the camera or the screen") }

    SetHead { bar: pg.bar; text: Tr.t("When open") }
    SetSwitch { bar: pg.bar; key: "islandHover"; icon: "󰇀"; title: Tr.t("Open on hover"); sub: Tr.t("When off, it opens on click") }
    Item {
        width: parent.width; height: 92
        SetRow { height: 92; bar: pg.bar; planetTop: true; icon: "󰕮"; title: Tr.t("Which tab opens first"); sub: Tr.t("Smart: Media while music plays, otherwise Dashboard") }
        Row {
            x: 56; y: 54; spacing: 7
            Repeater {
                model: [{ v: -1, t: Tr.t("Last") }, { v: 9, t: Tr.t("Smart") }, { v: 0, t: "Dashboard" }, { v: 1, t: Tr.t("Media") }, { v: 2, t: Tr.t("Performance") }, { v: 3, t: Tr.t("Weather") }]
                PillButton { required property var modelData; bar: pg.bar; text: modelData.t; lit: Prefs.o.islandTab === modelData.v; onClicked: Prefs.o.islandTab = modelData.v }
            }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Short hints") }
    SetSwitch { bar: pg.bar; key: "osd"; icon: "󰕾"; title: Tr.t("Volume bar in the Island"); sub: Tr.t("Appears when the volume changes") }
    SetSlider {
        visible: Prefs.o.osd; bar: pg.bar; key: "osdMs"; min: 600; max: 5000; step: 200
        fmt: v => (v / 1000).toFixed(1).replace(".", Tr.comma) + Tr.t(" s"); icon: "󰔛"; title: Tr.t("How long it shows")
        sub: Tr.t("After the last change")
    }
    SetSwitch { bar: pg.bar; key: "hintKeys"; icon: "󰪛"; title: "Caps Lock, Num Lock"; sub: Tr.t("When switched; not kept in the list") }
    SetSwitch { bar: pg.bar; key: "hintAudio"; icon: "󰓃"; title: Tr.t("Change of audio device"); sub: Tr.t("Which speaker or microphone took over") }
    SetSwitch { bar: pg.bar; key: "hintModes"; icon: "󰖔"; title: "Night Shift, " + Tr.t("Do not disturb"); sub: Tr.t("What switched them: you, the schedule or the hour; without a sound") }
}
