pragma Singleton
import QtQuick
import Quickshell

// The timer of the island. Its end is kept as a time of day, so neither sleep nor a restart of the shell makes it wrong.
Singleton {
    id: root
    readonly property bool paused: Prefs.ready && Prefs.o.timerLeft > 0
    readonly property bool running: Prefs.ready && Prefs.o.timerEnd > 0
    readonly property bool active: running || paused
    property int left: 0                        // seconds
    readonly property real part: active && Prefs.o.timerLen > 0 ? 1 - Math.max(0, Math.min(1, left / Prefs.o.timerLen)) : 0       // 0..1, how far round
    readonly property string text: show(left)
    signal finished(int secs, bool late)

    function show(s) {
        const two = n => String(n).padStart(2, "0"), h = Math.floor(s / 3600);
        return (h > 0 ? h + ":" + two(Math.floor(s / 60) % 60) : Math.floor(s / 60)) + ":" + two(s % 60);
    }
    function span(s) { return Tr.f("%1 min", Math.max(1, Math.round(s / 60))); }
    function _now() { return Date.now() / 1000; }

    function start(mins) {
        const s = Math.round(Math.max(1, Math.min(1440, mins)) * 60);
        Prefs.o.timerLen = s;
        Prefs.o.timerLeft = 0;
        Prefs.o.timerEnd = root._now() + s;
        root.look();
    }
    function pause() { if (!root.running) return; root.look(); if (!root.running) return; Prefs.o.timerLeft = Math.max(1, root.left); Prefs.o.timerEnd = 0; }
    function resume() { if (!root.paused) return; Prefs.o.timerEnd = root._now() + Prefs.o.timerLeft; Prefs.o.timerLeft = 0; root.look(); }
    function stop() { Prefs.o.timerEnd = 0; Prefs.o.timerLeft = 0; root.left = 0; }
    function add(mins) {
        if (!root.active) { root.start(mins); return; }
        Prefs.o.timerLen += mins * 60;
        if (root.paused) Prefs.o.timerLeft += mins * 60; else Prefs.o.timerEnd += mins * 60;
        root.look();
    }
    function look() {
        if (root.paused) { root.left = Prefs.o.timerLeft; return; }
        if (!root.running) return;
        const rest = Prefs.o.timerEnd - root._now();
        root.left = Math.max(0, Math.ceil(rest - 0.05));
        if (rest > 0.05) return;
        const secs = Prefs.o.timerLen;
        root.stop();
        if (rest > -43200) root.finished(secs, rest < -30);      // what ended half a day ago is no news any more
    }
    // Once a second, on the second; only while it runs
    Timer {
        running: root.running; repeat: true; triggeredOnStart: true
        interval: 1000
        onTriggered: { root.look(); const off = Math.round((Prefs.o.timerEnd - root._now()) * 1000) % 1000; interval = off > 100 ? off : 1000; }
    }
    onPausedChanged: look()
}
