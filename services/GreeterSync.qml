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
    function look() { flag.reload(); }          // it was switched on or off meanwhile
    FileView { id: flag; path: gs.folder + "on"; printErrors: false; onLoaded: { gs.on = true; soon.restart(); } onLoadFailed: gs.on = false }
    FileView { path: gs.on ? Paths.style : ""; printErrors: false; watchChanges: true; onFileChanged: { reload(); soon.restart(); } }
    FileView { path: gs.on ? Paths.prefs : ""; printErrors: false; watchChanges: true; onFileChanged: { reload(); soon.restart(); } }
    FileView { path: gs.on ? Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-wall" : ""; printErrors: false; watchChanges: true; onFileChanged: { reload(); soon.restart(); } }
    // Several of them change together
    Timer { id: soon; interval: 250; onTriggered: if (sync.running) restart(); else sync.running = true }
    Process { id: sync; command: ["python3", Quickshell.shellPath("scripts/greeter.py"), "sync"] }
}
