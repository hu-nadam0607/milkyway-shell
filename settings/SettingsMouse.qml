import QtQuick
import qs.core
import qs.services

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property var times: v => (v / 100).toFixed(1).replace(".", Tr.comma) + "×"
    readonly property var signed: v => (v > 0 ? "+" : "") + v
    visible: setup.ready
    spacing: 9

    InputSetup { id: setup; onFailed: pg.win.sys.say(Tr.t("Nem sikerült elmenteni")) }

    SetHead { bar: pg.bar; text: Tr.t("Egér") }
    SetSlider { bar: pg.bar; store: setup; key: "speed"; min: -100; max: 100; step: 5; fmt: pg.signed; icon: "󰍽"; title: Tr.t("Mutató sebessége"); sub: Tr.t("0 a gyári érték") }
    SetSwitch { bar: pg.bar; store: setup; key: "flat"; invert: true; icon: "󰓅"; title: Tr.t("Gyorsítás"); sub: Tr.t("Gyors mozdulatra messzebb megy a mutató; játékhoz sokan kikapcsolják") }
    SetSlider { bar: pg.bar; store: setup; key: "scroll"; min: 25; max: 400; step: 25; fmt: pg.times; icon: "󰹹"; title: Tr.t("Görgetés sebessége") }
    SetSwitch { bar: pg.bar; store: setup; key: "natural"; icon: "󰹹"; title: Tr.t("Fordított görgetés"); sub: Tr.t("A tartalom mozog a görgővel, mint a telefonon") }
    SetSwitch { bar: pg.bar; store: setup; key: "left"; icon: "󰩂"; title: Tr.t("Balkezes egér"); sub: Tr.t("Felcseréli a két gombot") }

    SetHead { visible: pg.pad; bar: pg.bar; text: "Touchpad" }
    readonly property bool pad: Boolean(setup.o.touchpad)
    SetSlider { visible: pg.pad; bar: pg.bar; store: setup; key: "padSpeed"; min: -100; max: 100; step: 5; fmt: pg.signed; icon: "󰍽"; title: Tr.t("Mutató sebessége"); sub: Tr.t("0 a gyári érték") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "tap"; icon: "󰩂"; title: Tr.t("Koppintás kattintásként") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "padNatural"; icon: "󰹹"; title: Tr.t("Fordított görgetés"); sub: Tr.t("A tartalom mozog az ujjaddal, mint a telefonon") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "padTyping"; icon: "󰌌"; title: Tr.t("Szünet gépelés közben"); sub: Tr.t("A tenyered nem mozdítja el a mutatót") }

    SetHead { bar: pg.bar; text: Tr.t("Egér és ablakok") }
    SetSwitch { bar: pg.bar; store: setup; key: "follow"; icon: "󰖲"; title: Tr.t("Az az ablak aktív, amelyik fölött a mutató van"); sub: Tr.t("Kattintás nélkül vált") }
    SetSwitch { bar: pg.bar; store: setup; key: "warp"; icon: "󰓾"; title: Tr.t("A mutató az aktív ablakhoz ugrik"); sub: Tr.t("Billentyűs váltáskor") }
}
