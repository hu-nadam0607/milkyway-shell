import QtQuick
import Quickshell.Io
import qs.core

// Talks to the Bluetooth agent. The process (scripts/bt_agent.py) lives only while pairing, visible or sending a file.
Item {
    id: ba
    property string script
    property var ask: null          // a question for the user: { id, kind, device, code, file, size }
    property var show: null         // a code to type on the other device
    property var transfer: null     // { name, way, ratio }
    property bool visibleOn: false
    property bool pairing: false
    readonly property bool needsText: ask !== null && (ask.kind === "pin" || ask.kind === "passkey")
    readonly property bool attention: ask !== null || show !== null
    signal result(bool ok, string text)
    signal note(string title, string text)      // how a transfer ended

    property var _queue: []
    function _send(o) {
        if (proc.running && proc.ready) { proc.write(JSON.stringify(o) + "\n"); return; }
        _queue = _queue.concat(o);
        proc.running = true;
    }
    function pair(mac) { ba.pairing = true; _send({ cmd: "pair", mac: mac }); }
    function setVisible(on) { _send({ cmd: "visible", on: on }); }
    function sendFile(mac) { _send({ cmd: "send", mac: mac }); }
    function cancel() { if (ba.transfer !== null) _send({ cmd: "cancel" }); }
    function reply(ok, text) {
        if (ba.ask === null) return;
        _send({ cmd: "reply", id: ba.ask.id, ok: ok, text: text || "" });
        ba.ask = null;
    }
    function glyph(icon) {
        const i = icon || "";
        return i === "phone" ? "󰄜" : i.startsWith("audio-head") ? "󰋋" : i.startsWith("audio") ? "󰓃" : i === "input-keyboard" ? "󰌌"
            : i === "input-mouse" ? "󰍽" : i === "input-gaming" ? "󰊴" : i === "computer" ? "󰌢" : "󰂯";
    }

    Process {
        id: proc
        property bool ready: false
        command: ["python3", ba.script]
        stdinEnabled: true
        onStarted: { ready = true; const q = ba._queue; ba._queue = []; for (const o of q) write(JSON.stringify(o) + "\n"); }
        onExited: {
            if (ba.transfer !== null) ba.note(ba.transfer.way === "in" ? Tr.t("Could not receive the file") : Tr.t("Could not send the file"), ba.transfer.name);
            ready = false; ba.ask = null; ba.show = null; ba.transfer = null; ba.visibleOn = false; ba.pairing = false;
            if (ba._queue.length > 0) Qt.callLater(() => proc.running = true);
        }
        stdout: SplitParser {
            onRead: line => {
                let e;
                try { e = JSON.parse(line); } catch (x) { return; }
                if (e.ev === "ask") { ba.show = null; ba.ask = e; }
                else if (e.ev === "show") ba.show = e;
                else if (e.ev === "closed") { ba.ask = null; ba.show = null; }
                else if (e.ev === "visible") ba.visibleOn = e.on;
                else if (e.ev === "progress") ba.transfer = e.name !== "" ? e : null;
                else if (e.ev === "note") ba.note(e.title, e.text);
                else if (e.ev === "result") { ba.pairing = false; ba.show = null; ba.result(e.ok, e.text); }
            }
        }
    }
}
