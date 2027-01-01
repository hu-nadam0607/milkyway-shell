pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What is started from the launcher, so that it can put the usual ones first, and what is pinned there. The counts stay on this
// computer, in the state folder: { id of the program: [points, day] }. A start is worth one point, and half of it is gone after two weeks.
Singleton {
    id: root
    readonly property int halfLife: 14
    property var counts: ({})
    readonly property int known: Object.keys(counts).length
    readonly property var pins: Prefs.o.pins === "" ? [] : Prefs.o.pins.split("\n")

    function _now(e) { return e[0] * Math.pow(0.5, Math.max(0, Date.now() / 86400000 - e[1]) / root.halfLife); }
    function points(id) { const e = Prefs.o.learn ? root.counts[id] : undefined; return e ? root._now(e) : 0; }
    function started(id) {
        if (!id || !Prefs.o.learn) return;
        const c = {};
        // What hasn't been used for months drops out
        for (const k in root.counts) if (k === id || root._now(root.counts[k]) > 0.02) c[k] = root.counts[k];
        c[id] = [Math.round((root.points(id) + 1) * 1000) / 1000, Math.round(Date.now() / 86400) / 1000];
        root.counts = c;
        file.setText(JSON.stringify(c));
    }
    function forget() { root.counts = {}; file.setText("{}"); }

    function pinned(id) { return root.pins.includes(id); }
    function pin(id) { if (id) Prefs.o.pins = (root.pinned(id) ? root.pins.filter(p => p !== id) : root.pins.concat([id])).join("\n"); }
    function up(id) {
        const p = root.pins.slice(), i = p.indexOf(id);
        if (i < 1) return;
        p.splice(i - 1, 0, p.splice(i, 1)[0]);
        Prefs.o.pins = p.join("\n");
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/milkyway-shell/launches.json"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: {
        try {
            const c = JSON.parse(file.text() || "{}"), ok = {};
            for (const k in c) if (Array.isArray(c[k]) && c[k].every(Number.isFinite)) ok[k] = c[k];
            root.counts = ok;
        } catch (e) {}
    }
}
