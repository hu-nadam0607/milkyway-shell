import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Takes one kind of screenshot: the whole screen, or a region the user selects
Scope {
    id: shot
    property bool region: false
    signal taken(string file)
    signal failed()

    // wait: ms for a panel to get out of the picture
    function start(wait) {
        if (proc.running) return;            // its selection is on the screen already
        delay.interval = Math.max(1, wait);
        delay.restart();
    }
    Timer { id: delay; onTriggered: proc.running = true }
    Process {
        id: proc
        command: [Quickshell.shellPath("scripts/screenshot.sh"), shot.region ? "region" : "full",
            shot.region ? Tr.t("Metszet") : "PrintScreen", String(Theme.accentBright).slice(-6)]
        stdout: StdioCollector { id: out }
        onExited: code => {
            if (code === 0) shot.taken(out.text.trim());
            else if (code !== 1) shot.failed();      // 1: the selection was cancelled
        }
    }
}
