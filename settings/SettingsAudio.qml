import QtQuick
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9
    Repeater {
        model: [[Tr.t("Kimenetek"), "sinks", "sink", "󰕾", "󰖁"], [Tr.t("Bemenetek"), "sources", "source", "󰍬", "󰍭"], [Tr.t("Aktív alkalmazások"), "streams", "stream", "󰎆", "󰖁"]]
        Column {
            id: sec
            required property var modelData
            readonly property string kind: modelData[2]
            readonly property var list: pg.win.sys.audio[modelData[1]] || []
            readonly property color tone: kind === "source" ? pg.bar.accent2Color : pg.bar.accentColor
            visible: list.length > 0
            width: pg.width
            spacing: 9
            SetHead { bar: pg.bar; text: sec.modelData[0]; tone: sec.tone }
            Repeater {
                model: sec.list
                SetRow {
                    id: row
                    required property var modelData
                    readonly property string key: sec.kind === "stream" ? modelData.id : modelData.name
                    bar: pg.bar; tone: sec.tone
                    on: Boolean(modelData.active)
                    clickable: sec.kind !== "stream" && !on
                    icon: modelData.mute ? sec.modelData[4] : sec.modelData[3]
                    title: modelData.description || modelData.name
                    sub: sec.kind === "stream" ? (modelData.media || "") : (on ? Tr.t("Aktív") : Tr.t("Kattints, hogy ez legyen az aktív"))
                    onClicked: pg.win.sys.run(["audio-set-" + sec.kind, modelData.name], Tr.t("Aktív: ") + title)
                    PillButton { bar: pg.bar; lit: row.modelData.mute; text: row.modelData.mute ? Tr.t("Némítva") : Tr.t("Némítás"); onClicked: pg.win.sys.run(["audio-toggle-" + sec.kind + "-mute", row.key], "") }
                    VolumeSlider { width: 170; anchors.verticalCenter: parent.verticalCenter; value: row.modelData.volume; muted: row.modelData.mute; accentColor: sec.tone; onMoved: pct => pg.win.sys.run(["audio-set-" + sec.kind + "-vol", row.key, String(pct)], "") }
                    Text { font.family: Theme.fontText; width: 38; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: row.modelData.volume + "%"; color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText }
                }
            }
        }
    }
}
