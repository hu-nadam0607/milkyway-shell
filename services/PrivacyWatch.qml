import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core

// Who is listening, watching or filming: programs that use the microphone, the camera or the picture of the screen. PipeWire, Niri and
// the kernel report it, nothing is asked for again and again. It only shows, it can't forbid anything.
Scope {
    id: pw
    required property var casts         // of Niri: { stream_id: cast }
    property bool recording: false      // our own recording has a sign of its own
    readonly property bool on: Prefs.ready && Prefs.o.privacy

    // What plays can be recorded too (our sound bars do that): only what comes from a microphone counts.
    // Whether a link is in use is only told about tracked ones, so first come all that could matter.
    readonly property var links: pw.on ? Pipewire.linkGroups.values.filter(g => g.source && g.target && (g.target.isStream && !pw.isSpeaker(g.source) || pw.isCamera(g.source) || pw.isShare(g.source))) : []
    PwObjectTracker { objects: pw.links.concat(pw.links.map(g => g.source)) }
    function isSpeaker(node) { return (node.type & PwNodeType.AudioSink) === PwNodeType.AudioSink; }
    // A microphone with effects on it (EasyEffects) is a virtual one, which only its class tells
    function isMic(node) { return !pw.isSpeaker(node) && ((node.type & PwNodeType.AudioSource) === PwNodeType.AudioSource || /^Audio\/Source/.test((node.properties || {})["media.class"] || "")); }
    function isCamera(node) { return /^(v4l2|libcamera)/.test(node.name); }
    function isShare(node) { return pw.shares.some(c => c.pw_node_id === node.id); }
    readonly property var live: pw.links.filter(g => g.state === PwLinkState.Active)
    readonly property var ears: pw.live.filter(g => g.target.isStream && pw.isMic(g.source)).map(g => g.target)
    readonly property var eyes: pw.live.filter(g => pw.isCamera(g.source)).map(g => g.target)
    readonly property var shares: Object.values(pw.casts).filter(c => c.is_active)
    readonly property var viewers: pw.live.filter(g => pw.isShare(g.source)).map(g => g.target)
    PwObjectTracker { objects: pw.ears.concat(pw.eyes, pw.viewers) }        // their properties only come for tracked ones

    property var openers: []            // programs that opened a camera themselves
    Process {
        id: camera
        command: ["setpriv", "--pdeathsig", "TERM", "python3", "-I", "-S", Quickshell.shellPath("scripts/camera_watch.py")]
        stdout: SplitParser { onRead: line => { try { pw.openers = JSON.parse(line); } catch (e) {} } }
        onExited: pw.openers = []
    }
    onOnChanged: camera.running = on
    Component.onCompleted: camera.running = on
    function look() { if (pw.on) camera.running = true; }       // something was plugged in, perhaps the first camera

    function title(s) {
        const e = s ? DesktopEntries.heuristicLookup(s) : null;
        return e ? e.name : s ? s.charAt(0).toUpperCase() + s.slice(1) : "";
    }
    // Level meters of sound settings only look at how loud it is
    function nameOf(node) {
        const p = node.properties || {};
        if (p["stream.monitor"] === "true" || (pw.recording && /gpu-screen-recorder/.test((p["application.name"] || "") + node.name + (p["application.process.binary"] || "")))) return null;
        return pw.title(p["application.process.binary"]) || p["application.name"] || node.name;
    }
    // Of programs that take the picture from Niri directly only the number is known. Read once, when one appears.
    property var pids: ({})
    onSharesChanged: {
        const m = {};
        for (const c of pw.shares) if (c.pid) m[c.pid] = pw.pids[c.pid] || pw.commOf(c.pid);
        pw.pids = m;
    }
    function commOf(pid) { comm.path = "/proc/" + pid + "/comm"; comm.reload(); return comm.text().trim(); }
    FileView { id: comm; blockLoading: true; printErrors: false }

    readonly property var found: {
        const names = list => Array.from(new Set(list.filter(n => n !== null)));
        const out = [], mic = names(pw.ears.map(pw.nameOf)), cam = names(pw.eyes.map(pw.nameOf).concat(pw.openers.map(pw.title)));
        const own = c => pw.recording && c.pid && /^gpu-screen/.test(pw.pids[c.pid] || "");
        const cast = pw.shares.filter(c => !own(c));
        const who = names(pw.viewers.map(pw.nameOf).concat(cast.filter(c => c.pid && !c.pw_node_id).map(c => pw.title(pw.pids[c.pid]))));
        if (mic.length) out.push({ kind: "mic", names: mic });
        if (cam.length) out.push({ kind: "cam", names: cam });
        if (cast.length) out.push({ kind: "screen", names: who });
        return out;
    }
    // A screenshot or a look at the devices is over in a moment; only what lasts is shown
    property var uses: []
    onFoundChanged: settle.restart()
    Timer {
        id: settle
        interval: 600
        onTriggered: {
            if (JSON.stringify(pw.found) === JSON.stringify(pw.uses)) return;
            pw.uses = pw.found;
        }
    }
}
