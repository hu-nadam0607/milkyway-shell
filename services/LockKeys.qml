import QtQuick
import Quickshell
import Quickshell.Io

// Tells when Caps Lock or Num Lock is switched, by the lights of the keyboard (scripts/lockkeys.sh)
Scope {
    id: lk
    property bool enabled: true
    readonly property bool caps: last !== null && last[0]
    signal switched(string key, bool on)

    property var last: null              // null until the first look, which isn't news
    Process {
        running: lk.enabled
        stdinEnabled: true
        command: ["bash", Quickshell.shellPath("scripts/lockkeys.sh")]
        onRunningChanged: lk.last = null
        stdout: SplitParser {
            onRead: line => {
                if (line === "gone") { lk.last = null; return; }
                const now = line.split(" ").map(x => x !== "0"), old = lk.last;
                lk.last = now;
                if (old === null) return;
                if (now[0] !== old[0]) lk.switched("caps", now[0]);
                if (now[1] !== old[1]) lk.switched("num", now[1]);
            }
        }
    }
}
