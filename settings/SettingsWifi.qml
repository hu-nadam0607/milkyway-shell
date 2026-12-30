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
        onSubmit: p => pg.win.sys.run(["net-join"], Tr.t("Kapcsolódás: ") + p.ssid, p)
    }
    SetRow { visible: (pg.d.ethernet || "") !== ""; bar: pg.bar; tone: Theme.c("#6EE7B7"); on: true; icon: "󰈀"; title: Tr.t("Vezetékes kapcsolat"); sub: pg.d.ethernet || "" }
    SetRow {
        visible: Boolean(pg.d.enabled) && (pg.d.activeSsid || "") !== ""
        bar: pg.bar; on: true
        icon: Theme.wifiIcon(pg.d.activeSignal || 0)
        title: pg.d.activeSsid || ""
        sub: [Tr.t("Csatlakozva"), pg.d.activeIp, pg.d.activeDevice, pg.d.activeSecurity, pg.d.activeSignal ? pg.d.activeSignal + "%" : ""].filter(x => x).join("  •  ")
        PillButton { bar: pg.bar; text: Tr.t("Elfelejt"); onClicked: pg.win.sys.run(["wifi-forget", pg.d.activeSsid], Tr.t("Törölve: ") + pg.d.activeSsid) }
        PillButton { bar: pg.bar; text: Tr.t("Leválasztás"); onClicked: pg.win.sys.run(["wifi-disconnect", pg.d.activeDevice || pg.d.activeSsid], Tr.t("Leválasztva")) }
    }
    Text { font.family: Theme.fontText; visible: !pg.d.enabled; text: pg.d.ok ? Tr.t("A Wi-Fi ki van kapcsolva.") : Tr.t("Betöltés…"); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
    SetHead { visible: Boolean(pg.d.enabled); bar: pg.bar; text: Tr.t("Elérhető hálózatok") }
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
            sub: [locked ? modelData.security : Tr.t("Nyílt"), modelData.band, modelData.signal + "%", modelData.saved ? "mentett" : ""].filter(x => x).join("  •  ")
            function join() {
                if (!modelData.saved && locked) pg.win.sys.form = { mode: modelData.security.includes("802.1X") ? "eap" : "psk", ssid: modelData.ssid };
                else pg.win.sys.run(["wifi-connect", modelData.ssid], Tr.t("Kapcsolódás: ") + modelData.ssid);
            }
            onClicked: join()
            PillButton { visible: net.modelData.saved; bar: pg.bar; text: Tr.t("Elfelejt"); onClicked: pg.win.sys.run(["wifi-forget", net.modelData.ssid], Tr.t("Törölve: ") + net.modelData.ssid) }
            PillButton { bar: pg.bar; text: Tr.t("Csatlakozás"); onClicked: net.join() }
        }
    }
    Text { font.family: Theme.fontText; visible: Boolean(pg.d.enabled) && nets.count === 0; text: pg.win.sys.scanning ? Tr.t("Keresés folyamatban…") : Tr.t("Nincs más hálózat a közelben."); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
    VpnList { width: parent.width; bar: pg.bar; info: pg.d; onAction: (args, hint) => pg.win.sys.run(args, hint); onHiddenRequested: pg.win.sys.form = { mode: "hidden" } }
}
