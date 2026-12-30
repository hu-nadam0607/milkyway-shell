import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property real half: (width - 9) / 2
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("Mi látszik a felső sávon") }
    Grid {
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "barWs", i: "󰕰", t: Tr.t("Munkaterületek"), d: Tr.t("Számozott kapszulák") },
                { k: "barMedia", i: "󰎆", t: Tr.t("Zene felirata"), d: Tr.t("Futó előadó és cím") },
                { k: "barBt", i: "󰂯", t: "Bluetooth", d: Tr.t("Ikon a sávon") },
                { k: "barWifi", i: "󰤨", t: "Wi-Fi", d: Tr.t("Ikon a sávon") },
                { k: "barVolume", i: "󰕾", t: Tr.t("Hangerő"), d: Tr.t("Ikon és százalék") },
                { k: "trayCollapse", i: "󰀘", t: Tr.t("Összecsukott tálca"), d: Tr.t("Ikonok csak egérre") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }

    // Free to combine: neither, one or both
    SetHead { bar: pg.bar; text: Tr.t("Kapszulák kinézete") }
    Grid {
        columns: 2; spacing: 9
        SetSwitch { width: pg.half; bar: pg.bar; key: "capFill"; icon: "󰄰"; title: Tr.t("Kapszulák"); sub: Tr.t("Színes perem és saját alap") }
        SetSwitch { width: pg.half; bar: pg.bar; key: "capSunk"; icon: "󰆧"; title: Tr.t("Süllyesztés"); sub: Tr.t("Fény és árnyék, mélység") }
    }

    SetHead { bar: pg.bar; text: Tr.t("Mi legyen kapszulában") }
    Grid {
        enabled: Prefs.capAny; opacity: enabled ? 1 : 0.4
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "capLeft", i: "󰵆", t: Tr.t("Bal kapszula"), d: Tr.t("Galaxis és munkaterületek köré") },
                { k: "capMedia", i: "󰎆", t: Tr.t("Zene kapszula"), d: Tr.t("A futó előadó és cím köré") },
                { k: "capTray", i: "󰀘", t: Tr.t("Tálca kapszula"), d: Tr.t("A háttérben futó appok köré") },
                { k: "capSystem", i: "󰐥", t: Tr.t("Jobb kapszula"), d: Tr.t("BT, Wi-Fi, hang, kikapcsolás") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }
}
