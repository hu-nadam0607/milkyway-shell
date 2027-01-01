import QtQuick
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9
    SetRow {
        readonly property var found: pg.win.sys.audio
        visible: found.ok === true && found.sinks.length + found.sources.length === 0
        bar: pg.bar; icon: "󰖁"; title: Tr.t("Sound"); sub: Tr.t("No output device available.")
    }
    Repeater {
        model: [[Tr.t("Outputs"), "sinks", "sink", "󰕾", "󰖁"], [Tr.t("Inputs"), "sources", "source", "󰍬", "󰍭"], [Tr.t("Active applications"), "streams", "stream", "󰎆", "󰖁"]]
        Column {
            id: sec
            required property var modelData
            readonly property string kind: modelData[2]
            readonly property var list: pg.win.sys.audio[modelData[1]] || []
            readonly property string idKey: kind === "stream" ? "id" : "name"
            readonly property string keys: pg.win.sys.keys(list, idKey)
            readonly property color tone: kind === "source" ? pg.bar.accent2Color : pg.bar.accentColor
            visible: list.length > 0
            width: pg.width
            spacing: 9
            SetHead { bar: pg.bar; text: sec.modelData[0]; tone: sec.tone }
            Repeater {
                model: JSON.parse(sec.keys)
                SetRow {
                    id: row
                    required property string modelData          // its key
                    readonly property var info: sec.list.find(d => d[sec.idKey] === modelData) || ({ name: "", volume: 0, mute: false })
                    bar: pg.bar; tone: sec.tone
                    on: Boolean(info.active)
                    clickable: sec.kind !== "stream" && !on
                    icon: info.mute ? sec.modelData[4] : sec.modelData[3]
                    title: info.description || info.name
                    sub: sec.kind === "stream" ? (info.media || "") : (on ? Tr.t("Active") : Tr.t("Click to make this the active one"))
                    onClicked: pg.win.sys.run(["audio-set-" + sec.kind, modelData], Tr.t("Active: ") + title)
                    PillButton {
                        bar: pg.bar; lit: row.info.mute; text: row.info.mute ? Tr.t("Muted") : Tr.t("Mute")
                        onClicked: pg.win.sys.run(["audio-toggle-" + sec.kind + "-mute", row.modelData], "")
                    }
                    VolumeSlider {
                        width: 170; anchors.verticalCenter: parent.verticalCenter; value: row.info.volume; muted: row.info.mute
                        accentColor: sec.tone
                        onMoved: pct => pg.win.sys.volume(sec.kind, row.modelData, pct)
                    }
                    Text {
                        font.family: Theme.fontText; width: 38; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight
                        text: row.info.volume + "%"; color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText
                    }
                }
            }
        }
    }
}
