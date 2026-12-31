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
            { blur: false, icon: "󰗌", title: Tr.t("Transparency"), desc: Tr.t("0% = solid, 80% = most transparent") },
            { blur: true, icon: "󰂵", title: Tr.t("Blur strength"), desc: Tr.t("0% = sharp background, 100% = strongest blur") }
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
            Text {
                font.family: Theme.fontText; width: 38; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight
                text: row.pct + "%"; color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText
            }
        }
    }
    SetSlider { bar: pg.bar; key: "shadow"; step: 5; icon: "󰘷"; title: Tr.t("Shadow"); sub: Tr.t("Around the frame and the panels; 0% = none") }
    Text {
        font.family: Theme.fontText
        width: parent.width; wrapMode: Text.WordWrap
        text: Tr.t("Used by the bar, the frame, the Island, the menus and this panel. Application windows follow the transparency too; their blur only switches on and off.")
        color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText
    }
}
