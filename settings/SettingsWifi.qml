import QtQuick
import qs.components
import qs.connect
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property var d: win.sys.wifi
    spacing: 9

    NetForm {
        width: parent.width
        bar: pg.bar
        form: pg.win.sys.form
        onCancel: { pg.win.sys.form = null; pg.win.refocus(); }
        onSubmit: p => pg.win.sys.run(["net-join"], Tr.t("Connecting: ") + p.ssid, p)
    }
    SetRow { visible: (pg.d.ethernet || "") !== ""; bar: pg.bar; tone: Theme.c("#6EE7B7"); on: true; icon: "󰈀"; title: Tr.t("Wired connection"); sub: pg.d.ethernet || "" }
    SetRow {
        visible: Boolean(pg.d.enabled) && (pg.d.activeSsid || "") !== ""
        bar: pg.bar; on: true
        icon: Theme.wifiIcon(pg.d.activeSignal || 0)
        title: pg.d.activeSsid || ""
        sub: [Tr.t("Connected"), pg.d.activeIp, pg.d.activeDevice, pg.d.activeSecurity, pg.d.activeSignal ? pg.d.activeSignal + "%" : ""].filter(x => x).join("  •  ")
        PillButton { visible: Boolean(pg.d.activeDevice); bar: pg.bar; lit: code.shown; text: Tr.t("QR code"); onClicked: code.toggle() }
        PillButton { bar: pg.bar; text: Tr.t("Forget"); onClicked: pg.win.sys.run(["wifi-forget", pg.d.activeSsid], Tr.t("Forgotten: ") + pg.d.activeSsid) }
        PillButton { bar: pg.bar; text: Tr.t("Disconnect"); onClicked: pg.win.sys.run(["wifi-disconnect", pg.d.activeDevice || pg.d.activeSsid], Tr.t("Disconnected")) }
    }
    WifiCode { id: code; width: parent.width; bar: pg.bar; device: pg.d.activeDevice || ""; ssid: pg.d.activeSsid || "" }
    Text { font.family: Theme.fontText; visible: !pg.d.enabled; text: pg.d.ok ? Tr.t("Wi-Fi is off.") : Tr.t("Loading…"); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
    SetHead { visible: Boolean(pg.d.enabled); bar: pg.bar; text: Tr.t("Available networks") }
    Repeater {
        id: nets
        model: pg.d.enabled ? (pg.d.networks || []).filter(n => !n.inUse) : []
        SetRow {
            id: net
            required property var modelData
            readonly property bool locked: (modelData.security || "") !== "" && modelData.security !== "--"
            bar: pg.bar; clickable: true
            icon: Theme.wifiIcon(modelData.signal)
            title: modelData.ssid
            sub: [locked ? modelData.security : Tr.t("Open"), modelData.band, modelData.signal + "%", modelData.saved ? Tr.t("saved") : ""].filter(x => x).join("  •  ")
            function join() {
                if (!modelData.saved && locked) pg.win.sys.form = { mode: modelData.security.includes("802.1X") ? "eap" : "psk", ssid: modelData.ssid };
                else pg.win.sys.run(["wifi-connect", modelData.ssid], Tr.t("Connecting: ") + modelData.ssid);
            }
            onClicked: join()
            PillButton { visible: net.modelData.saved; bar: pg.bar; text: Tr.t("Forget"); onClicked: pg.win.sys.run(["wifi-forget", net.modelData.ssid], Tr.t("Forgotten: ") + net.modelData.ssid) }
            PillButton { bar: pg.bar; text: Tr.t("Connect"); onClicked: net.join() }
        }
    }
    Text {
        font.family: Theme.fontText; visible: Boolean(pg.d.enabled) && nets.count === 0
        text: pg.win.sys.scanning ? Tr.t("Searching…") : Tr.t("No other networks nearby."); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
    }
    VpnList { width: parent.width; bar: pg.bar; info: pg.d; onAction: (args, hint) => pg.win.sys.run(args, hint); onHiddenRequested: pg.win.sys.form = { mode: "hidden" } }
}
