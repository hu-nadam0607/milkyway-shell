import QtQuick
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    Repeater {
        model: [
            { blur: false, icon: "󰗌", title: Tr.t("Átlátszóság"), desc: Tr.t("0% = teljesen fedő, 80% = legáttetszőbb") },
            { blur: true, icon: "󰂵", title: Tr.t("Blur erőssége"), desc: Tr.t("0% = éles háttér, 100% = legerősebb elmosás") }
        ]
        SetRow {
            id: row
            required property var modelData
            readonly property int pct: modelData.blur ? Math.round(Theme.glassBlur * 100) : Math.round((1 - Theme.glassOpacity) * 100)
            bar: pg.bar
            icon: modelData.icon; title: modelData.title; sub: modelData.desc
            VolumeSlider {
                width: 230; anchors.verticalCenter: parent.verticalCenter
                value: row.pct
                maxValue: row.modelData.blur ? 100 : 80
                accentColor: pg.bar.accentColor
                onMoved: p => { if (row.modelData.blur) pg.win.style.setGlass(Theme.glassOpacity, p / 100); else pg.win.style.setGlass(1 - p / 100, Theme.glassBlur); }
            }
            Text { font.family: Theme.fontText; width: 38; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: row.pct + "%"; color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText }
        }
    }
    SetSlider { bar: pg.bar; key: "shadow"; step: 5; icon: "󰘷"; title: Tr.t("Árnyék"); sub: Tr.t("A keret és a panelek körül; 0% = nincs") }
    Text {
        font.family: Theme.fontText
        width: parent.width; wrapMode: Text.WordWrap
        text: Tr.t("A sáv, a keret, az Island, a menük és ez a panel is ezt használja. Az átlátszóságot az alkalmazásablakok is követik; náluk a blur csak be- és kikapcsol.")
        color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText
    }
}
