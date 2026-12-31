import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// What the login screen shows. The shell leaves it in a folder that everybody may read (scripts/greeter.py).
Item {
    id: gd
    visible: false
    readonly property string folder: (Quickshell.env("MILKYWAY_GREETER") || "/var/lib/milkyway-greeter") + "/"
    readonly property string memory: Quickshell.env("MILKYWAY_GREETER_STATE") || ""      // the session chosen last
    property string user: ""
    property var layouts: []
    property color accentRaw: "#C07BFF"
    property color accent2Raw: "#7BA8FF"
    readonly property color accent: Theme.readable(accentRaw)
    readonly property color accent2: Theme.readable(accent2Raw)
    property date now: new Date()
    Timer { interval: 1000; repeat: true; running: true; onTriggered: gd.now = new Date() }

    readonly property string greeting: {
        const h = gd.now.getHours();
        return h >= 4 && h < 10 ? Tr.t("Good morning!") : h >= 10 && h < 18 ? Tr.t("Hello!") : Tr.t("Good evening!");
    }

    // --- Sessions ---
    property var sessions: []
    property int chosen: 0
    readonly property var session: sessions[chosen] || null
    function remember() { if (gd.memory !== "" && gd.session) last.setText(gd.session.id); }
    FileView { id: last; path: gd.memory; blockLoading: true; blockWrites: true; printErrors: false }
    Process {
        running: true
        command: ["python3", Quickshell.shellPath("scripts/greeter.py"), "sessions"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { gd.sessions = JSON.parse(this.text); } catch (e) { return; }
                gd.chosen = Math.max(0, gd.sessions.findIndex(s => s.id === (last.text() || "").trim()));
            }
        }
    }

    // --- Keyboard: only Niri knows which layout is on ---
    property var names: []
    property int layout: 0
    readonly property string layoutName: (gd.layouts[gd.layout] || gd.names[gd.layout] || "").toUpperCase()
    function nextLayout() { if (gd.names.length > 1) Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"]); }
    Process {
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                if (!line.includes("KeyboardLayout")) return;
                try {
                    const e = JSON.parse(line);
                    if (e.KeyboardLayoutsChanged) { gd.names = e.KeyboardLayoutsChanged.keyboard_layouts.names; gd.layout = e.KeyboardLayoutsChanged.keyboard_layouts.current_idx; }
                    else if (e.KeyboardLayoutSwitched) gd.layout = e.KeyboardLayoutSwitched.idx;
                } catch (err) {}
            }
        }
    }

    // --- Network ---
    property string netIcon: ""
    Process {
        id: net
        command: ["sh", "-c", "export LC_ALL=C; nmcli -t -f TYPE,STATE device; nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = this.text.trim().split("\n"), up = t => l.some(x => x.startsWith(t + ":connected"));
                gd.netIcon = l[0] === "" ? "" : up("ethernet") ? "󰈀" : up("wifi") ? Theme.wifiIcon(Number((l.find(x => x.startsWith("*:")) || "*:0").slice(2))) : "󰤮";
            }
        }
    }
    Timer { interval: 10000; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (!net.running) net.running = true }

    // --- Whose computer it is, and how it looks ---
    FileView {
        path: gd.folder + "greeter.json"
        blockLoading: true
        printErrors: false
        onLoaded: { try { const g = JSON.parse(text()); gd.user = g.user || ""; gd.layouts = g.layouts || []; } catch (e) {} }
    }
    FileView {
        path: Paths.style
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const s = JSON.parse(text());
                if (s.opacity > 0) Theme.glassOpacity = s.opacity;
                Theme.glassBlur = typeof s.blur === "number" ? s.blur / 100 : (s.blur === false ? 0 : 0.36);
                Theme.glassWallpaper = s.wallpaper || "";
                if (s.accent) gd.accentRaw = s.accent;
                if (s.accent2) gd.accent2Raw = s.accent2;
            } catch (e) {}
        }
    }
    Binding { target: Theme; property: "accent"; value: gd.accent }
}
