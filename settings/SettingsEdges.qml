import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property real half: (width - 9) / 2
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("What opens by itself on hover") }
    Grid {
        columns: 2; spacing: 9
        Repeater {
            model: [
                { k: "edgeLauncher", i: "󰵆", t: Tr.t("Applications"), d: Tr.t("Galaxy icon; otherwise click") },
                { k: "edgePower", i: "󰐥", t: Tr.t("Power"), d: Tr.t("Top right; otherwise click") },
                { k: "edgeNotifs", i: "󰂚", t: Tr.t("Notifications"), d: Tr.t("Right edge; Mod+N always opens it") },
                { k: "edgeWallpaper", i: "󰸉", t: Tr.t("Wallpapers"), d: Tr.t("Bottom left corner") },
                { k: "edgeQuick", i: "󰒓", t: Tr.t("Quick switches"), d: Tr.t("Bottom right corner; otherwise a click") },
                { k: "quickTab", i: "󰒓", t: Tr.t("Quick switch tab"), d: Tr.t("Bottom right corner") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }
    SetSlider { bar: pg.bar; key: "hoverWait"; min: 0; max: 600; step: 20; fmt: v => "+" + v + " ms"; icon: "󰔛"; title: Tr.t("Delay before opening"); sub: Tr.t("More time: fewer accidental openings") }
}
