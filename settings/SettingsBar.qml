import QtQuick
import qs.components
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
                { k: "barTitle", i: "󰖯", t: Tr.t("Ablak címe"), d: Tr.t("Az Island kapszulájában") },
                { k: "barMedia", i: "󰎆", t: Tr.t("Zene felirata"), d: Tr.t("Futó előadó és cím") },
                { k: "viz", i: "󰺢", t: Tr.t("Hangjelző"), d: Tr.t("Mozgó sávok zene közben") },
                { k: "barBt", i: "󰂯", t: "Bluetooth", d: Tr.t("Ikon a sávon") },
                { k: "barWifi", i: "󰤨", t: "Wi-Fi", d: Tr.t("Ikon a sávon") },
                { k: "barVolume", i: "󰕾", t: Tr.t("Hangerő"), d: Tr.t("Ikon és százalék") },
                { k: "trayCollapse", i: "󰀘", t: Tr.t("Összecsukott tálca"), d: Tr.t("Ikonok csak egérre") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Kapszulák és jelzések") }
    Flow {
        width: parent.width; spacing: 9
        Repeater {
            model: [
                { k: "capLeft", i: "󰵆", t: Tr.t("Bal kapszula"), d: Tr.t("Galaxis és munkaterületek köré") },
                { k: "capMedia", i: "󰎆", t: Tr.t("Zene kapszula"), d: Tr.t("A futó előadó és cím köré") },
                { k: "capTray", i: "󰀘", t: Tr.t("Tálca kapszula"), d: Tr.t("A háttérben futó appok köré") },
                { k: "capSystem", i: "󰐥", t: Tr.t("Jobb kapszula"), d: Tr.t("BT, Wi-Fi, hang, kikapcsolás") },
                { k: "notifTab", i: "󰍩", t: Tr.t("Üzenet fül"), d: Tr.t("Mutatja, hol az értesítés") },
                { k: "quickTab", i: "󰒓", t: Tr.t("Gyorskapcsoló fül"), d: Tr.t("Jobb alsó sarok") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }

    SetHead { bar: pg.bar; text: "Island" }
    SetSwitch { bar: pg.bar; key: "islandHover"; icon: "󰇀"; title: Tr.t("Nyitás egérre"); sub: Tr.t("Kikapcsolva kattintásra nyílik") }
    Item {
        width: parent.width; height: 92
        SetRow { height: 92; bar: pg.bar; planetTop: true; icon: "󰕮"; title: Tr.t("Melyik füllel nyíljon"); sub: Tr.t("Okos: zene közben Média, máskor Dashboard") }
        Row {
            x: 56; y: 54; spacing: 7
            Repeater {
                model: [{ v: -1, t: Tr.t("Utolsó") }, { v: 9, t: Tr.t("Okos") }, { v: 0, t: "Dashboard" }, { v: 1, t: Tr.t("Média") }, { v: 2, t: Tr.t("Teljesítmény") }, { v: 3, t: Tr.t("Időjárás") }]
                PillButton { required property var modelData; bar: pg.bar; text: modelData.t; lit: Prefs.o.islandTab === modelData.v; onClicked: Prefs.o.islandTab = modelData.v }
            }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Mi nyíljon magától egérre") }
    Grid {
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "edgeLauncher", i: "󰵆", t: Tr.t("Alkalmazások"), d: Tr.t("Galaxis ikon; különben kattintás") },
                { k: "edgePower", i: "󰐥", t: Tr.t("Kikapcsolás"), d: Tr.t("Jobb felső; különben kattintás") },
                { k: "edgeNotifs", i: "󰂚", t: Tr.t("Értesítések"), d: Tr.t("Jobb szél; Mod+N mindig nyitja") },
                { k: "edgeWallpaper", i: "󰸉", t: Tr.t("Háttérképek"), d: Tr.t("Bal alsó sarok") },
                { k: "edgeQuick", i: "󰒓", t: Tr.t("Gyorskapcsolók"), d: Tr.t("Jobb alsó sarok; különben kattintás") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }
    SetSlider { bar: pg.bar; key: "hoverWait"; min: 0; max: 600; step: 20; fmt: v => "+" + v + " ms"; icon: "󰔛"; title: Tr.t("Várakozás nyitás előtt"); sub: Tr.t("Több idő: kevesebb véletlen nyitás") }
}
