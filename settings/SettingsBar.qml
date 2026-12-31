import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property real half: (width - 9) / 2
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("What the top bar shows") }
    Grid {
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "barWs", i: "󰕰", t: Tr.t("Workspaces"), d: Tr.t("Numbered capsules") },
                { k: "barMedia", i: "󰎆", t: Tr.t("Music label"), d: Tr.t("Scrolling artist and title") },
                { k: "barBt", i: "󰂯", t: "Bluetooth", d: Tr.t("Icon on the bar") },
                { k: "barWifi", i: "󰤨", t: "Wi-Fi", d: Tr.t("Icon on the bar") },
                { k: "barVolume", i: "󰕾", t: Tr.t("Volume"), d: Tr.t("Icon and percentage") },
                { k: "barBright", i: "󰃠", t: Tr.t("Brightness"), d: Tr.t("Where the screen can be told") },
                { k: "trayCollapse", i: "󰀘", t: Tr.t("Collapsed tray"), d: Tr.t("Icons only on hover") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }

    // Free to combine: neither, one or both
    SetHead { bar: pg.bar; text: Tr.t("Look of the capsules") }
    Grid {
        columns: 2; spacing: 9
        SetSwitch { width: pg.half; bar: pg.bar; key: "capFill"; icon: "󰄰"; title: Tr.t("Capsules"); sub: Tr.t("Coloured edge, ground of their own") }
        SetSwitch { width: pg.half; bar: pg.bar; key: "capSunk"; icon: "󰆧"; title: Tr.t("Sunken"); sub: Tr.t("Light and shadow, depth") }
    }

    SetHead { bar: pg.bar; text: Tr.t("What sits in a capsule") }
    Grid {
        enabled: Prefs.capAny; opacity: enabled ? 1 : 0.4
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "capLeft", i: "󰵆", t: Tr.t("Left capsule"), d: Tr.t("Around galaxy and workspaces") },
                { k: "capMedia", i: "󰎆", t: Tr.t("Music capsule"), d: Tr.t("Around artist and title") },
                { k: "capTray", i: "󰀘", t: Tr.t("Tray capsule"), d: Tr.t("Around background apps") },
                { k: "capSystem", i: "󰐥", t: Tr.t("Right capsule"), d: Tr.t("BT, Wi-Fi, sound, power") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }
}
