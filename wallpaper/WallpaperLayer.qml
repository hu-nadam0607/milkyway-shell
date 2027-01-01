import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.frame

// The wallpaper's own layer, and the choreography of changing it:
// prepare -> load on every surface -> wave and border colours together -> settle.
Scope {
    id: wl

    property var bar: null
    readonly property var screen: bar ? bar.screen : null
    property string target: ""       // last one asked for
    property string current: ""      // the one on screen
    property bool busy: false
    property bool videoStarted: false
    property bool videoLive: false   // mpvpaper is running and our own layer is hidden
    property bool film: false        // the wallpaper is a live one, whether it moves or not
    readonly property bool filmWanted: Prefs.o.wpLive && !Theme.lean && !Theme.calm
    onFilmWantedChanged: if (!wl.busy) wl.followFilm()
    function followFilm() { if (!wl.filmWanted) wl.stopFilm(); else if (wl.film && !wl.videoStarted) wl.play(); }
    property real lastRequest: 0
    property point nextOrigin: Qt.point(1280, 540)
    property var job: null
    readonly property string helper: Quickshell.shellPath("scripts/wallpapers.py")
    readonly property string stateFile: Paths.lastWallpaper

    signal accentsChanged(color a, color b)

    Component.onCompleted: Theme.wpManaged = true

    // Changes that start in the shell (picker, > Random)
    function apply(path, ox, oy) {
        if (!path || path === wl.target) return;
        wl.lastRequest = Date.now();
        wl.nextOrigin = Qt.point(ox, oy);
        wl.target = path;
        if (wl.current === "") wl.fresh = true;
        if (!wl.busy) wl.prepare();
    }
    // Changes from outside (last_wallpaper or style.json); ignores the echo of our own
    function external(path) {
        if (!path || path === wl.target || path.indexOf("/milkyway_thumbs/") !== -1) return;
        if (Date.now() - wl.lastRequest < 5000) return;
        if (wl.current === "") { wl.target = path; if (!wl.busy) wl.prepare(); }
        else wl.apply(path, wl.nextOrigin.x, wl.nextOrigin.y);
    }
    function random(ox, oy, folder) {
        if (randomProc.running) return;
        wl.nextOrigin = Qt.point(ox, oy);
        randomProc.command = ["python3", wl.helper, "random", wl.target, folder || ""];
        randomProc.running = true;
    }

    function prepare() {
        wl.busy = true;
        wl.job = null;
        prepProc.command = ["python3", wl.helper, "prep", wl.target];
        prepProc.running = true;
    }
    function done() {
        wl.busy = false;
        if (wl.target !== wl.current) wl.prepare(); else wl.followFilm();
    }
    function abort() {
        console.warn("Could not load wallpaper:", wl.target);
        Theme.wpSetBack("");
        wl.target = wl.current;
        wl.busy = false;
        // The wallpaper was gone at startup: pick one that exists, once
        if (wl.current === "" && !wl.rescued) { wl.rescued = true; wl.random(1280, 540); }
    }
    property bool rescued: false
    property bool fresh: false           // the first one was chosen here instead of remembered, so nobody knows of it yet

    Process {
        id: randomProc
        stdout: StdioCollector { onStreamFinished: wl.apply(this.text.trim(), wl.nextOrigin.x, wl.nextOrigin.y) }
    }
    Process {
        id: prepProc
        stdout: StdioCollector {
            onStreamFinished: {
                try { wl.job = JSON.parse(this.text); } catch (e) { wl.abort(); return; }
                if (wl.job.path !== wl.target) { wl.prepareAgain.restart(); return; }
                const same = wl.resizing && wl.job.full === (Theme.wpFront === 0 ? Theme.wpSlot0 : Theme.wpSlot1);
                wl.resizing = false;
                if (same) { wl.done(); return; }
                if (wl.current === "") {
                    if (wl.fresh) {
                        wl.fresh = false;
                        wl.lastRequest = Date.now();
                        wl.accentsChanged(wl.rgb(wl.job.c1), wl.rgb(wl.job.c2));
                        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" > \"$2\"; exec python3 \"$3\" sync \"$1\"", "_", wl.job.path, wl.stateFile, Quickshell.shellPath("scripts/style.py")]);
                    }
                    Prefs.o.wpLight = wl.job.light === true;
                    Theme.wpSetFront(wl.job.full); wl.current = wl.job.path; wl.settle(); wl.done(); return; }
                Theme.wpSetBack(wl.job.full);
                loadWait.tries = 0;
                loadWait.start();
            }
        }
    }
    // Someone chose another one meanwhile, so prepare that
    property Timer prepareAgain: Timer { interval: 1; onTriggered: wl.prepare() }

    Timer {
        id: loadWait
        property int tries: 0
        interval: 25
        repeat: true
        onTriggered: {
            tries++;
            if (win.broken || tries > 200) { stop(); wl.abort(); }
            else if (win.loaded && Theme.wpBackReady) { stop(); wl.begin(); }
        }
    }

    function rgb(c) { return Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, 1); }
    function begin() {
        wl.lastRequest = Date.now();
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" > \"$2.tmp\" && mv \"$2.tmp\" \"$2\"", "_", wl.job.path, wl.stateFile]);
        Theme.wpOrigin = wl.nextOrigin;
        Theme.wpSeed = Math.random() * 40;
        Theme.wpAccent = wl.rgb(wl.job.c1);
        Theme.wpAccent2 = wl.rgb(wl.job.c2);
        wl.stopFilm();
        Prefs.o.wpLight = wl.job.light === true;       // the theme follows, if it is on auto
        wl.accentsChanged(Theme.wpAccent, Theme.wpAccent2);
        Quickshell.execDetached(["python3", wl.helper, "sweep", wl.job.path, String(Theme.wpColorMs)]);
        wave.restart();
    }
    NumberAnimation {
        id: wave
        target: Theme
        property: "wpProg"
        from: 0.0; to: 1.0
        duration: Theme.wpDuration
        easing.type: Easing.InOutSine
        onFinished: {
            Theme.wpFlip();
            wl.current = wl.job.path;
            wl.settle();
            wl.done();
        }
    }

    // awww crashes when Niri goes away under it (its own bug, main.rs unwraps a broken pipe). "milkyway logout" stops it first; for every
    // other way out the limit of 1 keeps the crash from leaving megabytes behind.
    // awww follows underneath without animation, so there's no empty background when the shell restarts
    FileView { id: wallFile; path: Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-wall"; printErrors: false }
    function settle() {
        wallFile.setText(wl.job.full);
        settleProc.running = false;
        settleProc.command = ["sh", "-c",
            "pgrep -x awww-daemon >/dev/null || { setsid -f prlimit --core=1:1 awww-daemon >/dev/null 2>&1; sleep 0.35; echo restack; }; awww img \"$1\" --transition-type none >/dev/null 2>&1", "_", wl.job.full];
        settleProc.running = true;
        wl.film = wl.job.video === true;
        if (wl.film && wl.filmWanted) wl.play();
        else if (wl.film) Quickshell.execDetached(["sh", "-c", "pkill -x mpvpaper"]);      // left behind by a shell that ran before
    }
    // Our own layer holds the still picture of the video, so that is what stays when it stops
    function stopFilm() {
        if (!wl.videoStarted) return;
        wl.videoStarted = false;
        videoProc.running = false;
        wl.videoLive = false;
        Quickshell.execDetached(["sh", "-c", "sleep 0.1; pkill -x mpvpaper"]);
    }
    function play() {
        wl.videoStarted = true;
        videoProc.running = false;
        videoProc.command = ["sh", "-c",
            "pgrep -x mpvpaper >/dev/null && { pkill -x mpvpaper; sleep 0.2; }; setsid -f mpvpaper -o 'no-audio loop hwdec=auto panscan=1.0 load-scripts=no' \"$1\" \"$2\" >/dev/null 2>&1; sleep 1.2; pgrep -x mpvpaper >/dev/null && echo ok",
            "_", Quickshell.screens.length > 1 || !wl.screen ? "*" : wl.screen.name, wl.job.path];
        videoProc.running = true;
    }
    Process {
        id: settleProc
        stdout: StdioCollector { onStreamFinished: if (this.text.indexOf("restack") !== -1) { wl.restack = true; Qt.callLater(() => wl.restack = false); } }
    }
    property bool restack: false
    // A screen came or went: a running video has to be told, a still picture is taken care of by the windows
    readonly property int screenCount: Quickshell.screens.length
    onScreenCountChanged: if (wl.videoLive && screenCount > 0 && !wl.busy) wl.settle()
    // The screen got more or fewer pixels: get the picture ready for that size
    property bool resizing: false
    function resized() { if (!wl.busy && wl.current !== "") { wl.resizing = true; wl.nextOrigin = Qt.point(wl.bar.scrW / 2, wl.bar.scrH / 2); wl.prepare(); } }
    Process {
        id: videoProc
        stdout: StdioCollector { onStreamFinished: if (this.text.trim() === "ok" && wl.job && wl.job.video && wl.videoStarted && !wl.busy) wl.videoLive = true }
    }

    readonly property bool hidden: videoLive || restack
    WallpaperWindow { id: win; screen: wl.screen; visible: !wl.hidden && wl.bar.alive; bar: wl.bar }
    // A video covers our layer, so there the shadow gets four narrow windows of its own
    LazyLoader { active: wl.videoLive && Prefs.o.shadow > 0; VideoShadow { bar: wl.bar } }
}
