import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Keeps the bar's colours and glass in step with style.json, and notices wallpapers changed behind our back.
// Everything is driven by file changes; nothing here polls.
Scope {
    id: sw
    property var bar
    property string wallpaper: ""
    property string _raw: ""
    onWallpaperChanged: bar.externalWallpaper(wallpaper)

    function rgb(c) { return Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, 1); }
    function apply(raw) {
        if (!raw || raw === _raw || Theme.glassEditing) return;
        try {
            const s = JSON.parse(raw);
            if (_raw !== "" && s.wallpaper) bar.externalWallpaper(s.wallpaper);
            _raw = raw;
            if (typeof s.opacity === "number") Theme.glassOpacity = Math.max(0, Math.min(1, s.opacity));
            if (typeof s.blur === "number") Theme.glassBlur = Math.max(0, Math.min(1, s.blur / 100));
            else if (typeof s.blur === "boolean") Theme.glassBlur = s.blur ? 0.36 : 0;
            bar.accentFixed = Array.isArray(s.fixedAccent);
            if (Array.isArray(s.accentRgb) && s.accentRgb.length === 3) bar.accentRaw = rgb(s.accentRgb);
            if (Array.isArray(s.accent2Rgb) && s.accent2Rgb.length === 3) bar.accent2Raw = rgb(s.accent2Rgb);
            Qt.callLater(() => sw.bar.accentReady = true);
        } catch (e) {}
    }

    FileView {
        id: styleFile
        path: Paths.style
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: sw.apply(text().trim())
    }
    Connections { target: Theme; function onGlassEditingChanged() { if (!Theme.glassEditing) styleFile.reload(); } }

    FileView {
        path: Paths.lastWallpaper
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { const p = text().trim(); if (p !== "") sw.wallpaper = p; }
    }

    // A plain "awww img" from a terminal only leaves a trace in awww's own cache, so watch that too
    Process {
        id: poll
        running: true
        command: ["sh", "-c", "sh \"$1\" >/dev/null; ls -td \"$HOME\"/.cache/awww/*/ 2>/dev/null | head -n1", "_", Quickshell.shellPath("scripts/poll.sh")]
        stdout: StdioCollector { onStreamFinished: { const d = this.text.trim(); if (d !== "" && sw.bar.screen) awwwFile.path = d + sw.bar.screen.name; } }
    }
    FileView { id: awwwFile; watchChanges: true; printErrors: false; onFileChanged: { reload(); pollDelay.restart(); } }
    Timer { id: pollDelay; interval: 1000; onTriggered: if (!poll.running) poll.running = true; else restart() }
}
