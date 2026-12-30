import QtQuick
import Quickshell
import Quickshell.Io

// Keyboard and mouse settings, kept in Niri's own configuration by scripts/keyboard.py. A "store" for SetSwitch and SetSlider.
Scope {
    id: is
    property var o: ({})
    property var all: []                 // every layout there is: { v, t }
    readonly property bool ready: o.layouts !== undefined
    signal failed()

    readonly property string _script: Quickshell.shellPath("scripts/keyboard.py")
    property var _next: ({})             // waiting to be saved
    property var _now: ({})              // being saved

    // Shows at once, saved when the slider has settled
    function set(key, value) {
        const c = {};
        c[key] = value;
        is.o = Object.assign({}, is.o, c);
        is._next = Object.assign({}, is._next, c);
        settle.restart();
    }
    function _save() {
        if (writer.running || Object.keys(is._next).length === 0) return;
        is._now = is._next;
        is._next = {};
        writer.command = ["python3", is._script, "set", JSON.stringify(is._now)];
        writer.running = true;
    }
    Timer { id: settle; interval: 350; onTriggered: is._save() }
    Process {
        id: writer
        onExited: code => {
            is._now = {};
            if (code !== 0) { is._next = {}; is.failed(); reader.running = true; }
            else if (!settle.running) is._save();
        }
    }
    Process {
        id: reader
        command: ["python3", is._script, "get"]
        running: true
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(this.text); is.all = d.all; delete d.all; is.o = d; } catch (e) { is.failed(); } } }
    }
    // The page was left before the last change got saved
    Component.onDestruction: {
        const rest = Object.assign({}, is._now, is._next);
        if (Object.keys(rest).length > 0) Quickshell.execDetached(["python3", is._script, "set", JSON.stringify(rest)]);
    }
}
