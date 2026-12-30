import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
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
        if (!wl.busy) wl.prepare();
    }
    // Changes from outside (last_wallpaper or style.json); ignores the echo of our own
    function external(path) {
        if (!path || path === wl.target || path.indexOf("/milkyway_thumbs/") !== -1) return;
        if (Date.now() - wl.lastRequest < 5000) return;
        if (wl.current === "") { wl.target = path; if (!wl.busy) wl.prepare(); }
        else wl.apply(path, wl.nextOrigin.x, wl.nextOrigin.y);
    }
    function random(ox, oy) {
        if (randomProc.running) return;
        wl.nextOrigin = Qt.point(ox, oy);
        randomProc.command = ["python3", wl.helper, "random", wl.target];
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
        if (wl.target !== wl.current) wl.prepare();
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
                if (wl.current === "") {
                    if (wl.rescued) { wl.lastRequest = Date.now(); Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" > \"$2\"; exec python3 \"$3\" sync \"$1\"", "_", wl.job.path, wl.stateFile, Quickshell.shellPath("scripts/style.py")]); }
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
            const img = Theme.wpFront === 0 ? layer1 : layer0;
            tries++;
            if (img.status === Image.Error || tries > 200) { stop(); wl.abort(); }
            else if (img.status === Image.Ready && Theme.wpBackReady) { stop(); wl.begin(); }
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
        if (wl.videoStarted) {
            wl.videoStarted = false;
            videoProc.running = false;
            wl.videoLive = false;
            Quickshell.execDetached(["sh", "-c", "sleep 0.1; pkill -x mpvpaper"]);
        }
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

    // awww follows underneath without animation, so there's no empty background when the shell restarts
    FileView { id: wallFile; path: Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-wall"; printErrors: false }
    function settle() {
        wallFile.setText(wl.job.full);
        settleProc.running = false;
        settleProc.command = ["sh", "-c",
            "pgrep -x awww-daemon >/dev/null || { setsid -f awww-daemon >/dev/null 2>&1; sleep 0.35; echo restack; }; awww img \"$1\" --transition-type none >/dev/null 2>&1", "_", wl.job.full];
        settleProc.running = true;
        if (wl.job.video) {
            wl.videoStarted = true;
            videoProc.running = false;
            videoProc.command = ["sh", "-c",
                "pgrep -x mpvpaper >/dev/null && { pkill -x mpvpaper; sleep 0.2; }; setsid -f mpvpaper -o 'no-audio loop hwdec=auto panscan=1.0 load-scripts=no' \"$1\" \"$2\" >/dev/null 2>&1; sleep 1.2; pgrep -x mpvpaper >/dev/null && echo ok",
                "_", wl.screen ? wl.screen.name : "DP-1", wl.job.path];
            videoProc.running = true;
        }
    }
    Process {
        id: settleProc
        stdout: StdioCollector { onStreamFinished: if (this.text.indexOf("restack") !== -1) { wl.restack = true; Qt.callLater(() => wl.restack = false); } }
    }
    property bool restack: false
    Process {
        id: videoProc
        stdout: StdioCollector { onStreamFinished: if (this.text.trim() === "ok" && wl.job && wl.job.video && !wl.busy) wl.videoLive = true }
    }

    PanelWindow {
        id: win
        screen: wl.screen
        visible: !wl.videoLive && !wl.restack
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "milkyway-wallpaper"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Image { id: layer0; anchors.fill: parent; opacity: exact ? 0 : 1; readonly property bool exact: win.fits(this); source: Theme.fileUrl(Theme.wpSlot0); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: true }
        Image { id: layer1; anchors.fill: parent; opacity: exact ? 0 : 1; readonly property bool exact: win.fits(this); source: Theme.fileUrl(Theme.wpSlot1); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: true }
        // Pictures at screen size need no cropping; only other sizes get a cropped copy
        function fits(i) { return i.status !== Image.Ready || (i.implicitWidth === win.width && i.implicitHeight === win.height); }
        ShaderEffectSource { id: src0; sourceItem: layer0.exact ? null : layer0; hideSource: true; width: 1; height: 1; opacity: 0 }
        ShaderEffectSource { id: src1; sourceItem: layer1.exact ? null : layer1; hideSource: true; width: 1; height: 1; opacity: 0 }
        readonly property var tex0: layer0.exact ? layer0 : src0
        readonly property var tex1: layer1.exact ? layer1 : src1

        ShaderEffect {
            anchors.fill: parent
            visible: (Theme.wpFront === 0 ? layer0 : layer1).status === Image.Ready
            property var fromTex: Theme.wpFront === 0 ? win.tex0 : win.tex1
            property var toTex: Theme.wpFront === 0 ? win.tex1 : win.tex0
            property real prog: Theme.wpProg
            property real glassy: 0.0
            property real seed: Theme.wpSeed
            property size screen: Qt.size(width, height)
            property point offset: Qt.point(0, 0)
            property size area: Qt.size(width, height)
            property point origin: Theme.wpOrigin
            property color accent: Theme.wpAccent
            property color accent2: Theme.wpAccent2
            fragmentShader: Qt.resolvedUrl("../shaders/wave.frag.qsb")
        }
        // The frame's shadow falls on the wallpaper only, never on a window
        FrameShadow { anchors.fill: parent; bar: wl.bar }
    }
    // A video covers our layer, so there the shadow gets four narrow windows of its own
    LazyLoader { active: wl.videoLive && Prefs.o.shadow > 0; VideoShadow { bar: wl.bar } }
}
