import QtQuick
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("Power mode") }
    PowerModes { visible: Power.able; width: parent.width; height: 52; bar: pg.bar; named: true }
    SetRow {
        bar: pg.bar; icon: Power.icon(Power.mode); on: Power.able
        title: Power.able ? Power.name(Power.mode) : Tr.t("Not available")
        sub: Power.able ? (Power.slowed || Power.about(Power.mode)) : Tr.f("It needs the package %1.", "power-profiles-daemon")
    }

    SetHead { visible: Battery.there; bar: pg.bar; text: Tr.t("Battery") }
    SetRow {
        visible: Battery.there; bar: pg.bar; icon: Battery.icon; tone: Theme.batteryColor(Battery.pct)
        title: Battery.pct + "%"; sub: Battery.status
    }
    SetSwitch { visible: Battery.there; bar: pg.bar; key: "barBattery"; icon: "󰁹"; title: Tr.t("On the bar"); sub: Tr.t("Icon and percentage") }
    SetSwitch { visible: Battery.there; bar: pg.bar; key: "battLow"; icon: Theme.batteryLow; title: Tr.t("Warn when it runs low"); sub: Tr.t("At 20, 10 and 5 percent; the last one even under Do not disturb") }
}
