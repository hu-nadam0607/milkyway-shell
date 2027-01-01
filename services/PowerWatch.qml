import QtQuick
import Quickshell
import qs.core

// Tells when the battery of the laptop runs low: at 20, 10 and 5 percent. The message goes when the charger comes.
// From a chosen percentage on it also switches to the power saver, until the charger comes.
Scope {
    id: pw
    required property var store          // the notifications
    signal plugged(bool on)
    readonly property var steps: [20, 10, 5]
    property int told: 100

    readonly property bool battery: Battery.there
    readonly property int pct: Battery.pct
    readonly property bool cord: Battery.plugged
    onPctChanged: check.restart()
    onBatteryChanged: check.restart()
    onCordChanged: { check.restart(); if (live) cordT.restart(); }

    // What comes in the first seconds isn't news
    property bool live: false
    Timer { interval: 4000; running: true; onTriggered: { pw.live = true; check.restart(); } }
    Timer { id: cordT; interval: 700; onTriggered: if (pw.battery) pw.plugged(pw.cord) }

    function clear() { const old = pw.store.history.find(x => x.icon === Theme.batteryLow && x.app === Tr.t("Battery")); if (old) pw.store.remove(old.key); }
    // Once per discharge: whoever chooses another mode after that keeps it
    Connections { target: Prefs.o; function onSaverAtChanged() { check.restart(); } }
    Connections { target: Power; function onModesChanged() { check.restart(); } }
    function save() {
        if (!Power.able || !Power.modes.includes("power-saver")) return;
        if (pw.cord) {
            if (Prefs.o.saverWas === "") return;
            if (Power.mode === "power-saver") Power.set(Prefs.o.saverWas);
            Prefs.o.saverWas = "";
        } else if (Prefs.o.saverWas === "" && pw.pct > 0 && pw.pct <= Prefs.o.saverAt) {
            Prefs.o.saverWas = Power.mode;
            Power.set("power-saver");
        }
    }
    Timer {
        id: check
        interval: 500
        onTriggered: {
            if (!pw.live || !pw.battery) return;
            pw.save();
            if (pw.cord) { if (pw.told < 100) { pw.told = 100; pw.clear(); } return; }
            const step = pw.steps.filter(s => pw.pct <= s).pop();
            if (step === undefined || step >= pw.told) return;
            pw.told = step;
            if (!Prefs.o.battLow) return;
            pw.clear();
            pw.store.post(Tr.t("Battery"), Tr.f("Battery low: %1%", pw.pct), Battery.status, Theme.batteryLow, step <= 5);
        }
    }
}
