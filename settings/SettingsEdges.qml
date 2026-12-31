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
                { k: "edgeWallpaper", i: "󰸉", t: Tr.t("Wallpapers"), d: Tr.t("Left edge; otherwise click") },
                { k: "edgeQuick", i: "󰒓", t: Tr.t("Quick switches"), d: Tr.t("Bottom edge; otherwise click") }
            ]
            SetSwitch { required property var modelData; width: pg.half; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d }
        }
    }
    SetHead { bar: pg.bar; text: Tr.t("Tabs on the edges; when off, only the icon stays") }
    Grid {
        columns: 3; spacing: 9
        Repeater {
            model: [
                { k: "wpTab", i: "󰸉", t: Tr.t("Wallpapers") },
                { k: "notifTab", i: "󰍩", t: Tr.t("Notifications") },
                { k: "quickTab", i: "󰒓", t: Tr.t("Switches") }
            ]
            SetSwitch { required property var modelData; width: (pg.width - 18) / 3; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t }
        }
    }
    SetHead { bar: pg.bar; text: Tr.t("What the quick switches show") }
    Grid {
        columns: 3; spacing: 9
        Repeater {
            model: [
                { k: "quickBt", i: "󰂯", t: "Bluetooth" },
                { k: "quickWifi", i: "󰤨", t: "Wi-Fi" },
                { k: "quickGame", i: "󰊗", t: Tr.t("Game mode") },
                { k: "quickLive", i: "󰕧", t: Tr.t("Live wallpaper") },
                { k: "quickShot", i: "󰄀", t: Tr.t("Screenshot") },
                { k: "quickRec", i: "󰑊", t: Tr.t("Recording"), d: pg.bar.recorder?.able ? "" : Tr.f("It needs the package %1.", "gpu-screen-recorder") }
            ]
            SetSwitch { required property var modelData; width: (pg.width - 18) / 3; bar: pg.bar; key: modelData.k; icon: modelData.i; title: modelData.t; sub: modelData.d || "" }
        }
    }
    SetSwitch {
        bar: pg.bar; key: "quickPower"; icon: "󰓅"; title: Tr.t("Power modes"); enabled: Power.able; opacity: enabled ? 1 : 0.5
        sub: Power.able ? Tr.t("Power saver, balanced or performance; above the other buttons") : Tr.f("It needs the package %1.", "power-profiles-daemon")
    }
    SetSlider { bar: pg.bar; key: "hoverWait"; min: 0; max: 600; step: 20; fmt: v => "+" + v + " ms"; icon: "󰔛"; title: Tr.t("Delay before opening"); sub: Tr.t("More time: fewer accidental openings") }
}
