import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property real half: (width - 9) / 2
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("Mi nyíljon magától egérre") }
    Grid {
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "edgeLauncher", i: "󰵆", t: Tr.t("Alkalmazások"), d: Tr.t("Galaxis ikon; különben kattintás") },
                { k: "edgePower", i: "󰐥", t: Tr.t("Kikapcsolás"), d: Tr.t("Jobb felső; különben kattintás") },
                { k: "edgeNotifs", i: "󰂚", t: Tr.t("Értesítések"), d: Tr.t("Jobb szél; Mod+N mindig nyitja") },
                { k: "edgeWallpaper", i: "󰸉", t: Tr.t("Háttérképek"), d: Tr.t("Bal alsó sarok") },
                { k: "edgeQuick", i: "󰒓", t: Tr.t("Gyorskapcsolók"), d: Tr.t("Jobb alsó sarok; különben kattintás") },
                { k: "quickTab", i: "󰒓", t: Tr.t("Gyorskapcsoló fül"), d: Tr.t("Jobb alsó sarok") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }
    SetSlider { bar: pg.bar; key: "hoverWait"; min: 0; max: 600; step: 20; fmt: v => "+" + v + " ms"; icon: "󰔛"; title: Tr.t("Várakozás nyitás előtt"); sub: Tr.t("Több idő: kevesebb véletlen nyitás") }
}
