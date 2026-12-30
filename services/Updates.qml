import QtQml
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Are there updates for the installed programs? scripts/updates.py asks every package manager on this computer; installing is up to the user.
// The first look waits until the login has calmed down, and the tray icon only shows up after it.
Scope {
    id: up
    property bool gaming: false
    property var sources: []            // [{ id, name, cmd, items: [[name, old, new]], error }]
    property var watch: []
    property bool ready: false
    property double checkedAt: 0
    readonly property bool checking: reader.running
    readonly property int total: sources.reduce((n, s) => n + s.items.length, 0)
    readonly property bool shown: Prefs.o.updOn && ready && sources.length > 0
    signal fresh()                      // something that wasn't there at the last look

    property double triedAt: 0
    property int failures: 0
    property var seen: ({})
    function check(known) {
        if (reader.running) { reader.redo = true; return; }
        triedAt = Date.now();
        reader.command = ["python3", Quickshell.shellPath("scripts/updates.py")].concat(known ? ["--known"] : [], Prefs.o.updSkip !== "" ? ["--skip", Prefs.o.updSkip] : []);
        reader.running = true;
    }
    function take(d) {
        const old = up.sources, seen = {};
        let news = false, failed = false;
        for (const s of d.sources) {
            // Offline or a server is down: what was known before still stands
            if (s.error !== "") { failed = true; const o = old.find(x => x.id === s.id); if (o) s.items = o.items; }
            for (const i of s.items) { const k = s.id + " " + i[0] + " " + i[2]; seen[k] = true; if (!up.seen[k]) news = true; }
        }
        up.seen = seen;
        up.failures = failed ? up.failures + 1 : 0;
        if (d.sources.some(s => s.error === "")) up.checkedAt = Date.now();
        up.sources = d.sources;
        if (JSON.stringify(d.watch) !== JSON.stringify(up.watch)) up.watch = d.watch;
        up.ready = true;
        if (news) up.fresh();
    }

    Process {
        id: reader
        property bool redo: false
        stdout: StdioCollector { onStreamFinished: { try { up.take(JSON.parse(this.text)); } catch (e) {} } }
        onExited: if (redo) { redo = false; soon.restart(); }
    }

    Timer { id: first; interval: 30000; running: Prefs.o.updOn; onTriggered: if (!up.ready) up.check(false) }
    // Looks at the clock now and then, so sleeping doesn't upset it. After a failure it tries sooner, but less and less often
    Timer {
        interval: 300000; repeat: true; running: Prefs.o.updOn
        onTriggered: {
            const every = Prefs.o.updHours * 3600000;
            if (!up.gaming && Date.now() - up.triedAt >= (up.failures > 0 ? Math.min(every, up.failures * 300000) : every) - 5000) up.check(false);
        }
    }
    // Installed or updated something: look again once it has gone quiet
    Timer { id: soon; interval: 12000; onTriggered: if (Prefs.o.updOn) up.check(true) }
    Instantiator {
        model: Prefs.o.updOn ? up.watch : []
        FileView { required property string modelData; path: modelData; preload: false; watchChanges: true; printErrors: false; onFileChanged: soon.restart() }
    }
    Connections { target: Prefs.o; function onUpdSkipChanged() { if (up.ready) { up.sources = up.sources.filter(s => !Prefs.o.updSkip.split(",").includes(s.id)); up.check(true); } } }
}
