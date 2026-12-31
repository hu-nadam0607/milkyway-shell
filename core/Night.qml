pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Night Shift: colour temperature and schedule. The helper (scripts/nightshift.py) only runs while it is on.
// The schedule only acts at its two times; whatever you switch by hand in between lasts until the next one.
Singleton {
    id: root
    readonly property bool on: Prefs.o.night
    property bool peek: false                   // preview while dragging the slider, even when switched off
    property string error: ""
    property int fade: 1500                     // length of the next fade in ms
    readonly property bool want: on || peek
    readonly property int kelvin: Prefs.o.nightK

    function toggle() { root.fade = 1500; Prefs.o.night = !Prefs.o.night; }
    function setKelvin(k) {
        Prefs.o.nightK = k;
        if (!root.on) { root.fade = 300; root.peek = true; peekT.restart(); }
    }
    Timer { id: peekT; interval: 2200; onTriggered: { root.fade = 900; root.peek = false; } }

    function hhmm(m) { return When.minutes(m); }

    // --- Schedule ---
    // The last time we passed: { on, key }. The key is saved, so it fires exactly once even after sleep or a restart.
    function lastEdge(now) {
        const from = Prefs.o.nightFrom, to = Prefs.o.nightTo, m = now.getHours() * 60 + now.getMinutes();
        const ago = t => (m - t + 1440) % 1440;
        const isOn = ago(from) < ago(to), t = isOn ? from : to;
        const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() - (t > m ? 1 : 0));
        return { on: isOn, key: Qt.formatDate(d, "yyyyMMdd") + "-" + from + "-" + to + (isOn ? "-on" : "-off") };
    }
    function check() {
        if (!Prefs.ready || !Prefs.o.nightAuto || Prefs.o.nightFrom === Prefs.o.nightTo) return;
        // The minute tick may come a few milliseconds early; without the margin we'd be a minute late
        const e = root.lastEdge(new Date(Date.now() + 1500));
        if (e.key === Prefs.o.nightMark) return;
        Prefs.o.nightMark = e.key;
        root.fade = root.settling ? 1500 : 20000;       // slow on schedule, quick after a change by hand
        root.settling = false;
        Prefs.o.night = e.on;
    }
    property bool settling: true
    SystemClock { enabled: Prefs.o.nightAuto; precision: SystemClock.Minutes; onDateChanged: root.check() }
    Timer { id: settle; interval: 600; onTriggered: { root.settling = true; root.check(); root.settling = false; } }
    Connections {
        target: Prefs.o
        function onNightAutoChanged() { if (Prefs.ready && Prefs.o.nightAuto) Prefs.o.nightMark = ""; settle.restart(); }
        function onNightFromChanged() { settle.restart(); }
        function onNightToChanged() { settle.restart(); }
    }

    // --- Helper process ---
    function send() {
        if (proc.running) proc.write(root.want ? root.kelvin + " " + root.fade + "\n" : "off " + root.fade + "\n");
        root.fade = 1500;
    }
    onWantChanged: { if (want) root.error = ""; if (want && !proc.running) proc.running = true; else send(); }
    onKelvinChanged: if (want && proc.running) { fade = 250; send(); }
    function begin() { root.check(); root.settling = false; }
    Connections { target: Prefs; function onReadyChanged() { root.begin(); } }
    Component.onCompleted: { if (Prefs.ready) begin(); if (want && !proc.running) proc.running = true; }
    Process {
        id: proc
        command: ["python3", "-I", "-S", Quickshell.shellPath("scripts/nightshift.py")]
        stdinEnabled: true
        onStarted: root.send()
        stdout: SplitParser {
            onRead: l => {
                root.error = l === "busy" ? Tr.t("Another program controls the screen colours") : (l === "unsupported" ? Tr.t("Not supported by the compositor") : "");
                if (root.error !== "") Quickshell.execDetached(["notify-send", "-a", "milkyway-shell", "Night Shift", root.error]);
            }
        }
        // Restarts if it was switched back on while fading out, or after a crash; gives up if the compositor can't do it
        onExited: code => { if (root.want && code !== 3 && code !== 4) again.restart(); }
    }
    Timer { id: again; interval: 300; onTriggered: if (root.want && !proc.running) proc.running = true }
}
