import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Mini visualiser in the island: sawari draws into an invisible terminal and we read the column heights back from it.
// Only runs during playback; the rest of the time there is no process at all.
// The inner --pdeathsig KILL matters: without its terminal sawari wouldn't quit but spin at full load on one core.
Item {
    id: viz
    property bool active: false
    property color c1: Theme.accent
    property color c2: Theme.accent
    readonly property bool live: active && levels.length > 0
    readonly property int cols: 8
    readonly property int rows: 4
    property var levels: []          // 0..1 per column
    property var _grid: []
    property var shown: []           // eased towards levels
    // Called by the bar's shared clock
    function step(dt) {
        const k = 1 - Math.exp(-dt / 0.035);
        viz.shown = viz.levels.map((v, i) => { const s = viz.shown[i] || 0; return s + (v - s) * k; });
    }

    implicitWidth: cols * 4 - 1
    implicitHeight: 18

    onActiveChanged: { viz.levels = []; viz._grid = []; proc.running = viz.active; }

    // Understands just the escapes sawari uses: cursor moves, clear, and colours (which are ignored)
    function feed(data) {
        const re = /\x1b\[([0-9;?]*)([A-Za-z])|([^\x1b\x00-\x1f])/g, g = viz._grid;
        let r = 0, c = 0, m;
        while ((m = re.exec(data)) !== null) {
            if (m[3] !== undefined) {
                if (r < viz.rows && c < viz.cols) g[r * viz.cols + c] = "▁▂▃▄▅▆▇█".indexOf(m[3]) + 1;
                c++;
            } else if (m[2] === "H") {
                const p = m[1].split(";");
                r = (Number(p[0]) || 1) - 1; c = (Number(p[1]) || 1) - 1;
            } else if (m[2] === "J") g.length = 0;
        }
        const out = [];
        for (let x = 0; x < viz.cols; x++) {
            let h = 0;
            for (let y = 0; y < viz.rows; y++) { const v = g[y * viz.cols + x] || 0; if (v > 0) { h = (viz.rows - 1 - y) * 8 + v; break; } }
            out.push(Math.min(1, Math.max(0, h / (viz.rows * 8) - 0.12) * 1.45));
        }
        viz.levels = out;
    }

    Process {
        id: proc
        command: ["setpriv", "--pdeathsig", "TERM", "script", "-qfec",
            "stty rows " + viz.rows + " cols " + viz.cols + "; exec setpriv --pdeathsig KILL sawari --no-hud --config '" + Quickshell.shellPath("scripts/sawari.toml") + "'", "/dev/null"]
        environment: ({ TERM: "xterm-256color", SAWARI_TRUECOLOR: "0" })
        stdout: SplitParser { splitMarker: "\x1b[?2026l"; onRead: data => { if (viz.active) viz.feed(data); } }
        onExited: { viz.levels = []; if (viz.active) retry.restart(); }
    }
    Timer { id: retry; interval: 5000; onTriggered: if (viz.active) proc.running = true }

    ShaderEffect {
        anchors.fill: parent
        readonly property var s: viz.shown
        property vector4d la: Qt.vector4d(s[0] || 0, s[1] || 0, s[2] || 0, s[3] || 0)
        property vector4d lb: Qt.vector4d(s[4] || 0, s[5] || 0, s[6] || 0, s[7] || 0)
        property color c1: viz.c1
        property color c2: viz.c2
        property size area: Qt.size(width, height)
        fragmentShader: Qt.resolvedUrl("../shaders/bars.frag.qsb")
    }
}
