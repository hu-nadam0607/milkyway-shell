import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// USB devices and the partitions of USB drives. Nothing polls: udev (and UDisks, while a drive is plugged in)
// tells when something happened, then scripts/backend/usb.py looks at it once and what changed is announced.
Scope {
    id: uw
    property var drives: []             // [{ id, name, size, parts: [{ dev, label, name, fs, size, free, mount, canMount, locked }] }]
    property string working: ""         // the partition or drive an action is running on
    readonly property bool present: drives.length > 0
    readonly property bool mounted: drives.some(d => d.parts.some(p => p.mount !== ""))
    signal event(string summary, string body, string icon)

    function mount(part) { act(["usb-mount", part.dev], part.dev, part.name); }
    function unmount(part) { act(["usb-unmount", part.dev], part.dev, part.name); }
    function eject(drive) { act(["usb-eject", drive.id], drive.id, drive.name); }
    function open(part) { Apps.run(["xdg-open", part.mount]); }

    // --- Watching ---
    readonly property string script: Quickshell.shellPath("scripts/sys_backend.py")
    property bool settling: true        // a drive needs a few seconds until all of its partitions are known
    Process {
        id: udev
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "udevadm", "monitor", "--udev", "--subsystem-match=usb/usb_device"]
        stdout: SplitParser { onRead: line => { if (line.startsWith("UDEV ")) { uw.settling = true; settled.restart(); soon.restart(); } } }
        onExited: again.start()
    }
    Timer { id: again; interval: 5000; onTriggered: udev.running = true }
    Timer { id: settled; interval: 15000; running: true; onTriggered: uw.settling = false }
    Process {
        running: uw.present || uw.settling
        command: ["setpriv", "--pdeathsig", "TERM", "udisksctl", "monitor"]
        stdout: SplitParser { onRead: soon.restart() }
    }
    Timer { id: soon; interval: 300; onTriggered: uw.look() }
    function look() { if (reader.running) reader.redo = true; else reader.running = true; }
    Process {
        id: reader
        property bool redo: false
        running: true
        command: ["python3", uw.script, "usb"]
        stdout: StdioCollector { onStreamFinished: { try { uw.take(JSON.parse(this.text)); } catch (e) {} } }
        onExited: if (redo) { redo = false; soon.restart(); }
    }

    // --- Telling what changed ---
    property var now: null              // the latest reading
    property var told: null             // what the user has been told about; null until the first reading
    function take(state) {
        const asked = uw.now === null, same = JSON.stringify(state) === JSON.stringify(uw.now);
        uw.now = state;
        if (JSON.stringify(state.drives) !== JSON.stringify(uw.drives)) uw.drives = state.drives;
        if (uw.told === null) { uw.told = uw.index(state); return; }
        if (same || action.running) return;
        if (asked) { uw.compare(); return; }        // our own doing, no need to wait
        // Wait until it's quiet. What seems gone gets longer: some devices drop out for a moment while they start up
        const cur = uw.index(state);
        quiet.interval = Object.keys(uw.told).some(k => !cur[k]) ? 2000 : 900;
        quiet.restart();
    }
    Timer { id: quiet; onTriggered: uw.compare() }
    function index(state) {
        const m = {};
        for (const d of state.devices) m[d.id] = { name: d.name, icon: d.icon, parts: null };
        for (const d of state.drives) m["drive " + d.id] = { name: d.name, icon: "󱊞", size: d.size, parts: d.parts };
        return m;
    }
    function compare() {
        const old = uw.told, cur = uw.index(uw.now);
        uw.told = cur;
        for (const k in old) if (!cur[k] && !old[k].silent) {
            const pulled = old[k].parts !== null && old[k].parts.some(p => p.mount !== "");
            uw.event(old[k].name, pulled ? Tr.t("Pulled out without unmounting, data may be lost") : Tr.t("Removed"), pulled ? "󰀦" : old[k].icon);
        }
        for (const k in cur) {
            const c = cur[k], o = old[k];
            if (!o) {
                const n = c.parts === null ? 0 : c.parts.length;
                uw.event(c.name, [Tr.t("Plugged in"), c.size || "", n > 0 ? Tr.f("partitions: %1", n) : ""].filter(x => x).join("  •  "), c.icon);
            }
            for (const p of c.parts || []) {
                const who = p.label || c.name + " – " + p.name;
                const q = o ? o.parts.find(x => x.dev === p.dev) : null, before = q ? q.mount : "";
                if (p.mount !== "" && before === "") uw.event(who, Tr.t("Mounted: ") + p.mount, "󱊞");
                else if (p.mount === "" && before !== "") uw.event(who, Tr.t("Unmounted"), "󱊞");
            }
        }
    }

    // --- Actions ---
    function act(args, id, name) {
        if (action.running) return;
        uw.working = id;
        action.name = name;
        action.command = ["python3", uw.script].concat(args);
        action.running = true;
    }
    Process {
        id: action
        property string name: ""
        property bool eject: command.length > 2 && command[2] === "usb-eject"
        stdout: StdioCollector {
            onStreamFinished: {
                let res = { ok: false, error: "" };
                try { res = JSON.parse(this.text); } catch (e) {}
                if (!res.ok) uw.event(action.name, Tr.t("Failed. ") + (res.error || ""), "󰀦");
                else if (action.eject) {
                    // That says it all: no separate notes about its partitions or about it being gone
                    uw.event(action.name, Tr.t("Safe to unplug"), "󱊞");
                    const t = Object.assign({}, uw.told), d = t["drive " + uw.working];
                    if (d) t["drive " + uw.working] = Object.assign({}, d, { parts: d.parts.map(p => Object.assign({}, p, { mount: "" })), silent: true });
                    uw.told = t;
                }
            }
        }
        onExited: { uw.working = ""; uw.now = null; soon.restart(); }
    }
}
