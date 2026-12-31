import QtQuick
import Quickshell.Bluetooth
import qs.components
import qs.connect
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property var d: win.sys.bt
    spacing: 9

    BtPrompt { width: parent.width; bar: pg.bar; onFocusWantedChanged: if (!focusWanted) pg.win.refocus() }
    SetRow {
        bar: pg.bar; on: pg.bar.bt.visibleOn; icon: "󰂯"
        title: pg.d.adapterAlias || "Bluetooth"
        sub: pg.d.noController ? Tr.t("No adapter found") : (pg.bar.bt.visibleOn ? Tr.t("Other devices can see it now, and it accepts files") : (pg.d.powered ? Tr.t("Visible and receiving: pair or send files from a phone") : Tr.t("Switched off")))
        Toggle { visible: Boolean(pg.d.powered); bar: pg.bar; on: pg.bar.bt.visibleOn; onToggled: pg.bar.bt.setVisible(!pg.bar.bt.visibleOn) }
    }
    Repeater {
        model: pg.d.powered ? [[Tr.t("Connected"), "connected"], [Tr.t("Paired devices"), "paired"], [Tr.t("Devices found"), "available"]] : []
        Column {
            id: sec
            required property var modelData
            readonly property string kind: modelData[1]
            readonly property var list: pg.d[kind] || []
            visible: list.length > 0 || kind === "available"
            width: pg.width
            spacing: 9
            SetHead { bar: pg.bar; text: sec.modelData[0]; tone: sec.kind === "connected" ? Theme.c("#7BE0A0") : pg.bar.accentColor }
            Repeater {
                model: sec.list
                SetRow {
                    id: row
                    required property var modelData
                    readonly property var dev: on ? (Bluetooth.devices.values.find(d => d.address.toUpperCase() === modelData.mac) || null) : null
                    readonly property int pct: dev && dev.batteryAvailable ? Math.round(dev.battery * 100) : -1
                    bar: pg.bar
                    on: sec.kind === "connected"
                    icon: pg.bar.bt.glyph(modelData.icon)
                    title: modelData.name
                    sub: modelData.mac + (pct >= 0 ? Tr.t("  •  Battery: ") + pct + "%" : "")
                    PillButton {
                        visible: sec.kind !== "available" && Boolean(row.modelData.canSend); bar: pg.bar; text: Tr.t("Send file")
                        onClicked: { pg.bar.bt.sendFile(row.modelData.mac); pg.bar.closeSettingsRequested(); }
                    }
                    PillButton {
                        visible: sec.kind !== "available"; bar: pg.bar; text: Tr.t("Remove")
                        onClicked: pg.win.sys.run(["bt-remove", row.modelData.mac], Tr.t("Removed: ") + row.modelData.name)
                    }
                    PillButton {
                        bar: pg.bar; lit: sec.kind !== "connected"
                        text: row.on ? Tr.t("Disconnect") : (sec.kind === "paired" ? Tr.t("Connect") : Tr.t("Pair"))
                        onClicked: {
                            const d = row.modelData;
                            if (row.on) pg.win.sys.run(["bt-disconnect", d.mac], Tr.t("Disconnected: ") + d.name);
                            else if (sec.kind === "paired") pg.win.sys.run(["bt-connect", d.mac], Tr.t("Connecting: ") + d.name);
                            else if (!pg.bar.bt.pairing) { pg.bar.bt.pair(d.mac); pg.win.sys.say(Tr.t("Pairing: ") + d.name); }
                        }
                    }
                }
            }
            Text {
                font.family: Theme.fontText; visible: sec.kind === "available" && sec.list.length === 0
                text: pg.win.sys.scanning ? Tr.t("Searching…") : Tr.t("Press Search to find a new device."); color: Theme.c("#8E9AAF")
                font.pixelSize: Theme.fsText
            }
        }
    }
}
