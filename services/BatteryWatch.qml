import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.core

// Tells once when the battery of a connected Bluetooth device gets low. BlueZ reports the changes, nothing is polled.
// The message stays in the list until it's thrown away; the next one comes only after the device has been charged.
Scope {
    id: bw
    required property var store          // the notifications, to see what is already there
    signal low(string name, int pct)
    readonly property int limit: 20
    readonly property int charged: 35    // many devices report in steps of 10 and waver between two of them

    readonly property var levels: {
        const m = {};
        for (const d of Bluetooth.devices.values) {
            const pct = d.connected && d.batteryAvailable ? Math.round(d.battery * 100) : 0;
            if (pct > 0) m[d.address] = { name: d.name || d.address, pct: pct };     // 0: not known yet
        }
        return m;
    }
    onLevelsChanged: settle.restart()
    property var state: ({})             // address: "ok" or "low"

    // The first value after connecting is sometimes a wrong one
    Timer {
        id: settle
        interval: 4000
        onTriggered: {
            for (const a in bw.levels) {
                const d = bw.levels[a], was = bw.state[a];
                if (d.pct > bw.limit) {
                    if (!was || d.pct >= bw.charged) bw.state[a] = "ok";
                } else if (was !== "low") {
                    bw.state[a] = "low";
                    const old = bw.store.history.find(x => x.icon === Theme.batteryLow && x.summary === d.name);
                    if (old && !was) continue;      // still there from before the shell was restarted
                    if (old) bw.store.remove(old.key);
                    bw.low(d.name, d.pct);
                }
            }
        }
    }
}
