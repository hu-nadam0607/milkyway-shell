import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Remembers what was copied (Settings > Programs). wl-paste waits for the clipboard to change and hands it to cliphist;
// secrets of password managers are left out by both. setpriv ends the waiting even if the shell gets killed.
Scope {
    component Watch: Process {
        property string kind
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", kind, "--watch", "python3", "-S", "-E", Quickshell.shellPath("scripts/clipboard.py"), "store", String(Prefs.o.clipMax)]
        running: Prefs.o.clipOn
    }
    Watch { kind: "text" }
    Watch { kind: "image" }
}
