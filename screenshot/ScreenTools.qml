import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Takes something off the screen that isn't a picture: the colour of a point, or the text of an area. Both end up on the clipboard.
Scope {
    id: st
    signal picked(string colour)
    signal read(string text, int lines)
    signal nothing()                     // no text there
    signal missing(string needed)       // the program for it, or the language of the shell

    // wait: ms for a panel to get out of the picture
    function pick(wait) { st._start(picker, wait); }
    function text(wait) { st._start(reader, wait); }
    function _start(proc, wait) {
        if (picker.running || reader.running) return;        // one selection at a time
        delay.proc = proc;
        delay.interval = Math.max(1, wait);
        delay.restart();
    }
    Timer { id: delay; property var proc: null; onTriggered: proc.running = true }

    // Niri asks for the point, and reads what is really there: Night Shift doesn't tint it
    Process {
        id: picker
        command: ["setpriv", "--pdeathsig", "TERM", "niri", "msg", "--json", "pick-color"]
        stdout: StdioCollector {
            onStreamFinished: {
                let c = null;
                try { c = JSON.parse(text); } catch (e) {}
                if (!c || !c.rgb) return;                     // given up with Esc
                const hex = "#" + c.rgb.map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0")).join("").toUpperCase();
                Quickshell.execDetached(["wl-copy", "--", hex]);
                st.picked(hex);
            }
        }
    }
    property bool told: false            // once is enough to hear about a missing language
    Process {
        id: reader
        command: ["python3", Quickshell.shellPath("scripts/read_text.py"), Prefs.o.lang, String(Theme.accentBright).slice(-6)]
        stdout: StdioCollector { id: out }
        onExited: code => {
            if (code === 3) { st.missing("tesseract"); return; }
            if (code !== 0) return;                           // 1: the selection was cancelled
            let r = null;
            try { r = JSON.parse(out.text); } catch (e) { return; }
            if (r.text === "") st.nothing(); else st.read(r.text.replace(/\s+/g, " "), r.lines);
            if (r.missing !== "" && !st.told) { st.told = true; st.missing(r.missing); }
        }
    }
}
