import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.core

// Tells when a Wi-Fi network or a Bluetooth device got connected or disconnected
Scope {
    id: lw
    signal event(string app, string summary, string body, string icon)
    property bool ready: false           // what is already connected at startup isn't news
    Timer { interval: 6000; running: true; onTriggered: { lw.toldWifi = lw.wifi; lw.toldBt = lw.bt; lw.ready = true; } }

    readonly property string wifi: {
        for (const d of Networking.devices.values) {
            if (d.type !== DeviceType.Wifi) continue;
            for (const n of d.networks.values) if (n.connected) return n.name;
        }
        return "";
    }
    readonly property var bt: {
        const m = {};
        for (const d of Bluetooth.devices.values) if (d.connected) m[d.address] = { name: d.name || d.address, icon: d.icon };
        return m;
    }
    property string toldWifi: ""
    property var toldBt: ({})
    onWifiChanged: wifiQuiet.restart()
    onBtChanged: btQuiet.restart()

    // Connections often drop and come back while they are being set up; only the outcome counts
    Timer {
        id: wifiQuiet
        interval: 1200
        onTriggered: {
            if (!lw.ready || lw.wifi === lw.toldWifi) return;
            if (lw.toldWifi !== "") lw.event("Wi-Fi", lw.toldWifi, Tr.t("Kapcsolat bontva"), "󰤮");
            if (lw.wifi !== "") lw.event("Wi-Fi", lw.wifi, Tr.t("Csatlakozva"), "󰤨");
            lw.toldWifi = lw.wifi;
        }
    }
    Timer {
        id: btQuiet
        interval: 1200
        onTriggered: {
            if (!lw.ready) return;
            const old = lw.toldBt, cur = lw.bt;
            lw.toldBt = cur;
            for (const k in old) if (!cur[k]) lw.event("Bluetooth", old[k].name, Tr.t("Kapcsolat bontva"), "󰂲");
            for (const k in cur) if (!old[k]) lw.event("Bluetooth", cur[k].name, Tr.t("Csatlakozva"), "󰂱");
        }
    }
}
