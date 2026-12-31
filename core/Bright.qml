pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Brightness of the screens: a monitor is told over its own cable (DDC/CI), a laptop's panel through logind.
// scripts/brightness.py does it and exits. It is asked when something may have changed, never by the clock.
Singleton {
    id: root
    property string output: ""                  // the main screen (set by TopBar)
    property var screens: []                    // { name, how, id, max, why }; "why" is empty if it can be told
    property var levels: ({})                   // name -> percent
    readonly property var able: screens.filter(s => s.why === "").map(s => s.name)
    readonly property string main: able.includes(output) ? output : able[0] || ""
    readonly property int level: levels[main] ?? 0
    signal stepped(int pct)                     // by a key

    function of(name) { return root.screens.find(s => s.name === name) || null; }
    function icon(pct) { return pct < 34 ? "󰃞" : pct < 67 ? "󰃟" : "󰃠"; }
    function reason(s) {
        if (!s) return "";
        if (s.why === "package") return Tr.f("It needs the package %1.", "ddcutil");
        if (s.why === "module") return Tr.t("The kernel module i2c-dev isn't loaded; restart the computer");
        if (s.why === "access") return Tr.t("No permission to talk to the monitor; restart the computer");
        return s.why === "silent" ? Tr.t("The monitor doesn't answer; look for DDC/CI in its own menu") : Tr.t("This screen can't be told from the computer");
    }

    // --- Asking ---
    property int tries: 0
    function look() { root.tries = 0; if (!ask.running) ask.running = true; }
    Connections { target: Quickshell; function onScreensChanged() { settle.restart(); } }
    Timer { id: settle; interval: 1500; onTriggered: root.look() }
    // One that is just waking up doesn't answer yet
    Timer { id: later; interval: 4000; onTriggered: if (!ask.running) ask.running = true }
    Process {
        id: ask
        command: ["python3", "-I", "-S", Quickshell.shellPath("scripts/brightness.py"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                let l;
                try { l = JSON.parse(this.text); } catch (e) { return; }
                if (tell.running || root.next !== null) return;          // being moved right now
                const v = {};
                for (const s of l) { v[s.name] = s.value; delete s.value; }
                if (JSON.stringify(v) !== JSON.stringify(root.levels)) root.levels = v;
                if (JSON.stringify(l) !== JSON.stringify(root.screens)) root.screens = l;
                if (l.some(s => s.why === "silent") && ++root.tries < 3) later.restart();
            }
        }
    }

    // --- Telling: one after the other, and only the latest ---
    property var next: null
    function set(name, pct) {
        const s = root.of(name);
        if (!s || s.why !== "") return;
        pct = Math.max(s.how === "backlight" ? 1 : 0, Math.min(100, Math.round(pct)));       // some panels go out at 0
        root.levels = Object.assign({}, root.levels, { [name]: pct });
        root.next = ["set", s.how, s.id, String(Math.max(s.how === "backlight" ? 1 : 0, Math.round(pct * s.max / 100)))];
        root.send();
    }
    function step(by) {
        if (root.main === "") return;
        root.set(root.main, root.level + by);
        root.stepped(root.level);
    }
    function send() {
        if (tell.running || gap.running || root.next === null) return;
        tell.command = ["python3", "-I", "-S", Quickshell.shellPath("scripts/brightness.py")].concat(root.next);
        root.next = null;
        tell.running = true;
    }
    Timer { id: gap; interval: 60; onTriggered: root.send() }
    Process { id: tell; onExited: code => { gap.restart(); if (code !== 0 && root.next === null) settle.restart(); } }
}
