import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.core

// Everything the lock screen shows, gathered on its own: it runs as a separate process and must not depend on the shell
Item {
    id: view
    visible: false
    property color accentRaw: "#C07BFF"
    property color accent2Raw: "#7BA8FF"
    readonly property color accent: Theme.readable(accentRaw)
    readonly property color accent2: Theme.readable(accent2Raw)
    property date now: new Date()
    property bool resting: false         // the screens are off: nobody needs to know about the network
    property var notifs: []
    property var net: ({ known: false, online: true, title: "", detail: "" })
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    Timer { interval: 1000; repeat: true; running: true; onTriggered: view.now = new Date() }

    function ago(ms) {
        const m = Math.floor((view.now.getTime() - ms) / 60000);
        return m < 1 ? Tr.t("now") : (m < 60 ? m + Tr.t(" min ago") : (m < 1440 ? Math.floor(m / 60) + Tr.t(" h ago") : Math.floor(m / 1440) + Tr.t(" d ago")));
    }

    // --- Bluetooth: battery is 0-100, or -1 when the device doesn't tell ---
    readonly property bool btOn: Bluetooth.defaultAdapter !== null && Bluetooth.defaultAdapter.enabled
    readonly property var btList: Bluetooth.devices.values.filter(d => d.connected).map(d => ({
        name: d.name || d.deviceName || d.address, icon: d.icon, pct: d.batteryAvailable ? Math.round(d.battery * 100) : -1
    }))
    function btIcon(i) {
        const known = [[/headset|headphone|audio/, 0xF02CB], [/mouse/, 0xF037D], [/keyboard/, 0xF030C], [/gaming/, 0xF0297], [/phone/, 0xF011C]].find(k => k[0].test(i));
        return String.fromCodePoint(known ? known[1] : 0xF00AF);
    }

    // The wallpaper the shell is showing right now, already at screen size, so it loads fast
    property string styleWall: ""
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-wall"
        blockLoading: true
        printErrors: false
        Component.onCompleted: { const p = text().trim(); if (p !== "") Theme.glassWallpaper = p; }
    }

    // Colours and glass come from the same style.json as in the shell
    FileView {
        path: Paths.style
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const s = JSON.parse(text());
                Theme.glassOpacity = s.opacity;
                Theme.glassBlur = typeof s.blur === "number" ? s.blur / 100 : (s.blur ? 0.36 : 0);
                view.styleWall = s.wallpaper || "";
                if (Theme.glassWallpaper === "" && s.wallpaper) Theme.glassWallpaper = s.wallpaper;   // for a live wallpaper this is a still of the video
                view.accentRaw = s.accent;
                view.accent2Raw = s.accent2;
            } catch (e) {}
        }
    }
    FileView {
        path: Paths.lastWallpaper
        blockLoading: true
        printErrors: false
        Component.onCompleted: if (Theme.glassWallpaper === "") Theme.glassWallpaper = text().trim()
    }
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-notifs.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { view.notifs = JSON.parse(text()); } catch (e) {} }
    }

    Process {
        id: netProc
        command: ["sh", "-c", "export LC_ALL=C; nmcli -t networking connectivity; nmcli -t -f TYPE,STATE,CONNECTION device; nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = this.text.trim().split("\n");
                if (l[0] === "") return;
                const up = t => l.some(x => x.startsWith(t + ":connected"));
                const wired = up("ethernet"), wifi = up("wifi");
                const online = (wired || wifi) && (l[0] === "full" || l[0] === "unknown");
                const line = l.find(x => x.startsWith("wifi:connected:")) || "";
                const ssid = line.slice("wifi:connected:".length).replace(/\\(.)/g, "$1");
                const sig = Number((l.find(x => x.startsWith("*:")) || "*:0").slice(2));
                view.net = {
                    known: true, online: online, wired: wired, wifi: wifi, signal: sig,
                    title: wifi ? (ssid || "Wi-Fi") : (wired ? Tr.t("Wired network") : Tr.t("No internet connection")),
                    detail: !(wired || wifi) ? Tr.t("Neither Wi-Fi nor a wired network is connected")
                        : (!online ? Tr.t("Connected, but no internet") + (l[0] === "portal" ? Tr.t(" (sign-in required)") : "")
                        : (wifi ? Tr.t("Wi-Fi • connected") + (wired ? Tr.t(" • wired too") : "") : Tr.t("Connected")))
                };
            }
        }
    }
    Timer { interval: 10000; repeat: true; running: !view.resting; triggeredOnStart: true; onTriggered: if (!netProc.running) netProc.running = true }
}
