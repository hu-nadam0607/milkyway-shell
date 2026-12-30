import QtQuick
import Quickshell
import Quickshell.Io

// Tries out new screen settings: they apply at once, but only stay if somebody says so within 15 seconds.
// The waiting is done by scripts/screens.py, which takes them back even if the shell is gone by then.
Scope {
    id: ss
    property bool asking: false
    property int left: 0                 // seconds
    readonly property bool busy: proc.running
    signal finished(bool kept, string error)

    function tryOut(changes) {
        if (proc.running) return;
        proc.answered = false;
        proc.command = ["python3", Quickshell.shellPath("scripts/screens.py"), "try", JSON.stringify(changes)];
        proc.running = true;
    }
    function answer(keep) {
        if (!ss.asking) return;
        ss.asking = false;
        proc.write(keep ? "keep\n" : "back\n");
    }

    Timer { interval: 1000; repeat: true; running: ss.asking; onTriggered: if (--ss.left <= 0) ss.answer(false) }
    Process {
        id: proc
        property bool answered: false
        stdinEnabled: true
        function done(kept, error) { if (answered) return; answered = true; ss.asking = false; ss.finished(kept, error); }
        stdout: SplitParser {
            onRead: line => {
                if (line === "applied") { ss.left = 15; ss.asking = true; }
                else if (line === "kept") proc.done(true, "");
                else if (line === "reverted") proc.done(false, "");
                else if (line.startsWith("error")) proc.done(false, line.slice(6));
            }
        }
        onExited: proc.done(false, "")
    }
}
