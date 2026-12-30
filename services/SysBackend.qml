import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Wi-Fi, Bluetooth and audio data for the drop-down panels and Settings, plus the commands that change them.
// scripts/sys_backend.py does the work and exits; nothing stays running in between.
Scope {
    id: sys
    property string kind: ""            // what the owner is showing: wifi, bt or audio
    property var wifi: ({ ok: false, enabled: false, ethernet: "", activeSsid: "", networks: [] })
    property var bt: ({ ok: false, powered: false, connected: [], paired: [], available: [] })
    property var audio: ({ ok: false, sinks: [], sources: [], streams: [] })
    property bool scanning: false
    property string message: ""         // a short status line, clears itself
    property var form: null             // the open password form: { mode, ssid, uuid }
    signal joined()                     // the network accepted what was typed into the form

    readonly property string script: Quickshell.shellPath("scripts/sys_backend.py")

    function say(text) { sys.message = text || ""; clear.restart(); }
    Timer { id: clear; interval: 2800; onTriggered: sys.message = "" }

    function store(what, data) { if (what === "wifi") sys.wifi = data; else if (what === "bt") sys.bt = data; else sys.audio = data; }
    function refresh(what) {
        const p = what === "wifi" ? wifiProc : (what === "bt" ? btProc : (what === "audio" ? audioProc : null));
        if (p && !p.running) p.running = true;
    }
    function scan() {
        if (scanProc.running) return;
        sys.scanning = true;
        scanProc.what = sys.kind;
        scanProc.running = true;
    }
    // Passwords go in "payload": they travel over stdin and never show up on a command line
    function run(args, text, payload) {
        if (args.length > 0 && action.running) return;
        if (text) sys.say(text);
        if (args.length === 0) return;
        action.payload = payload || null;
        action.what = sys.kind;
        action.command = ["python3", sys.script].concat(args);
        action.running = true;
    }

    component Fetch: Process {
        id: f
        property string what
        command: ["python3", sys.script, what]
        stdout: StdioCollector { onStreamFinished: { try { sys.store(f.what, JSON.parse(this.text)); } catch (e) {} } }
    }
    Fetch { id: wifiProc; what: "wifi" }
    Fetch { id: btProc; what: "bt" }
    Fetch { id: audioProc; what: "audio" }
    Fetch { id: scanProc; command: ["python3", sys.script, what + "-scan"]; onExited: sys.scanning = false }

    Process {
        id: action
        property string what: ""
        property var payload: null
        stdinEnabled: true
        onStarted: { if (payload !== null) write(JSON.stringify(payload) + "\n"); payload = null; }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(this.text);
                    if (res.needsPassword && res.ssid) {
                        sys.form = { mode: res.mode || "psk", ssid: res.ssid, uuid: res.uuid || "", hidden: Boolean(res.hidden) };
                        sys.say(res.error || Tr.t("Password required: ") + res.ssid);
                    } else if (!res.ok && res.error) sys.say(res.error);
                    else if (sys.form !== null) { sys.form = null; sys.joined(); }
                } catch (e) {}
            }
        }
        onExited: sys.refresh(action.what)
    }
}
