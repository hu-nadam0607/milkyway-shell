import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Keeps the login screen in step: it always shows the wallpaper the computer was switched off with.
// Costs nothing on computers without it: then there is no folder to fill, and nothing is watched.
Scope {
    id: gs
    readonly property string folder: "/var/lib/milkyway-greeter/"
    property bool on: false

    // Switching it on, off or renewing it (Settings, System, Login screen). The question for the password closes Settings, and a
    // process of that page would end with it, taking the question along. So it runs here, and the page is opened again afterwards.
    readonly property bool busy: change.running
    property bool changed: false
    property string note: ""
    signal finished()
    function turn(what) { if (busy) return; note = ""; change.what = what; change.running = true; }
    Process {
        id: change
        property string what: ""
        command: ["pkexec", Quickshell.shellPath("scripts/greeter-setup.sh"), what, Prefs.o.lang]
        stderr: StdioCollector { id: said }
        onExited: code => {
            if (code === 0) gs.changed = true;
            // 126 and 127: no password was given, or not the right one
            gs.note = code === 0 ? "" : code === 126 || code === 127 ? Tr.t("Nothing was changed.") : said.text.trim().split("\n").pop();
            gs.look();
            gs.finished();
        }
    }

    function look() { flag.reload(); }          // it was switched on or off meanwhile
    FileView { id: flag; path: gs.folder + "on"; printErrors: false; onLoaded: { gs.on = true; soon.restart(); } onLoadFailed: gs.on = false }
    FileView { path: gs.on ? Paths.style : ""; printErrors: false; watchChanges: true; onFileChanged: { reload(); soon.restart(); } }
    FileView { path: gs.on ? Paths.prefs : ""; printErrors: false; watchChanges: true; onFileChanged: { reload(); soon.restart(); } }
    FileView { path: gs.on ? Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-wall" : ""; printErrors: false; watchChanges: true; onFileChanged: { reload(); soon.restart(); } }
    // Several of them change together
    Timer { id: soon; interval: 250; onTriggered: if (sync.running) restart(); else sync.running = true }
    Process { id: sync; command: ["python3", Quickshell.shellPath("scripts/greeter.py"), "sync"] }
}
