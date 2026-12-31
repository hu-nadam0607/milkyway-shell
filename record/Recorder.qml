import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Records the screen, or an area of it, with gpu-screen-recorder: the graphics card does the encoding.
// Without that package "able" stays false, and nothing in the shell offers it.
Scope {
    id: rec
    property bool able: false
    readonly property bool busy: proc.running        // from the selection on
    property bool active: false                      // really recording
    property bool region: false
    property string file: ""
    property int secs: 0
    readonly property string time: rec.clock(rec.secs)
    signal saved(string file, bool region, string time)
    signal broken(string file, string time)          // it ended by itself; what there is of it was kept
    signal failed()

    function clock(s) {
        const two = n => String(n).padStart(2, "0"), h = Math.floor(s / 3600);
        return (h > 0 ? h + ":" + two(Math.floor(s / 60) % 60) : Math.floor(s / 60)) + ":" + two(s % 60);
    }
    // wait: ms for a panel to get out of the picture
    function start(region, wait) {
        if (proc.running) return;
        rec.region = region;
        rec.file = "";
        const sound = [Prefs.o.recSound ? "default_output" : "", Prefs.o.recMic ? "default_input" : ""].filter(s => s !== "").join("|");
        proc.command = [Quickshell.shellPath("scripts/record.sh"), region ? "region" : "full", region ? Tr.t("Area") : Tr.t("Fullscreen"), sound,
            String(Theme.accentBright).slice(-6), String(wait / 1000)];
        proc.running = true;
    }
    function stop() { if (rec.active) proc.signal(2); }
    function look() { if (!rec.able) finder.running = true; }

    property real _since: 0
    function _count() { rec.secs = Math.floor((Date.now() - rec._since + 50) / 1000); }
    Timer { interval: 1000; repeat: true; running: rec.active; onTriggered: rec._count() }
    Process {
        id: proc
        stdout: SplitParser { onRead: line => { rec.file = line; rec._since = Date.now(); rec.secs = 0; rec.active = true; } }
        onExited: code => {
            const was = rec.active;
            if (was) rec._count();
            rec.active = false;
            if (code === 0 && was) rec.saved(rec.file, rec.region, rec.time);
            else if (was && rec.secs >= 2) rec.broken(rec.file, rec.time);
            else if (code !== 1 || was) rec.failed();       // 1: the selection was cancelled
        }
    }
    Process { id: finder; running: true; command: ["sh", "-c", "command -v gpu-screen-recorder && command -v setpriv"]; onExited: code => rec.able = code === 0 }
}
