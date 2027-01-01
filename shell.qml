//@ pragma Env QSG_RHI_DISABLE_DISK_CACHE=1
// Above: Qt would save its pipelines each time a window goes and wait for the disk meanwhile. After sleep that kept the lock screen away
// for seconds, until a hard disk had spun up. The graphics driver has a cache of its own, so starting takes no longer.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.auth
import qs.bar
import qs.clipboard
import qs.core
import qs.draw
import qs.emoji
import qs.help
import qs.lock
import qs.notifications
import qs.quick
import qs.record
import qs.screenshot
import qs.services
import qs.settings
import qs.welcome
import qs.wallpaper

// Entry point. Holds the open/closed state of the big panels and wires the modules together;
// how each of them looks and works is up to the folder it lives in.
ShellRoot {
    id: root

    property bool expanded: false
    property bool launcherOpen: false
    property bool powerMenuOpen: false
    property bool settingsOpen: false
    property string settingsTab: "wifi"
    property bool notifPanelOpen: false
    property bool quickOpen: false
    property bool volumeOsdVisible: false
    property bool notifVisible: false
    property var toast: ({ app: "", summary: "", body: "", icon: "" })

    // --- Only one panel at a time ---
    function closeOthers(keep) {
        if (keep !== "launcher") root.launcherOpen = false;
        if (keep !== "power") root.powerMenuOpen = false;
        if (keep !== "settings") root.settingsOpen = false;
        if (keep !== "notifs") root.notifPanelOpen = false;
        if (keep !== "quick") root.quickOpen = false;
        if (keep !== "wallpapers") wpPicker.closePicker();
        if (keep !== "welcome") welcome.close();
        if (keep !== "card") root.card = "";
    }
    function toggleLauncher() {
        root.closeOthers("launcher");
        root.expanded = false;
        root.volumeOsdVisible = false;
        root.notifVisible = false;
        root.launcherOpen = !root.launcherOpen;
        if (root.launcherOpen) topBar.focusLauncher();
    }
    // Cards that only exist while they are open: "clip", "keys", "emoji" or "draw"
    property string card: ""
    function toggleCard(which) {
        root.closeOthers("card");
        root.expanded = false;
        topBar.activePopup = "";
        root.card = root.card === which ? "" : which;
        if (root.card === "clip") clipCard.activeAsync = true;
        if (root.card === "keys") keysCard.activeAsync = true;
        if (root.card === "emoji") emojiCard.activeAsync = true;
    }
    property string drawFile: ""
    function draw(file) {
        if (root.card === "draw") return;            // one at a time
        root.drawFile = file;
        root.toggleCard("draw");
        drawCard.activeAsync = true;
    }
    function togglePower() { root.closeOthers("power"); root.powerMenuOpen = !root.powerMenuOpen; }
    function toggleSettings() { root.closeOthers("settings"); root.settingsOpen = !root.settingsOpen; }
    function openSettings(page) {
        root.closeOthers("settings");
        root.settingsTab = page || "wifi";
        root.settingsOpen = true;
    }
    function toggleNotifPanel() {
        if (!root.notifPanelOpen) {
            root.closeOthers("notifs");
            root.expanded = false;
            root.notifVisible = false;
            topBar.activePopup = "";
        }
        root.notifPanelOpen = !root.notifPanelOpen;
    }
    function toggleQuick() {
        if (topBar.quickEmpty) { root.openSettings("edges"); return; }       // nothing in it: that is where to change it
        if (!root.quickOpen) { root.closeOthers("quick"); topBar.activePopup = ""; }
        root.quickOpen = !root.quickOpen;
    }
    function showWeather(fx) {
        root.launcherOpen = false;
        root.volumeOsdVisible = false;
        root.notifVisible = false;
        root.expanded = true;
        topBar.showWeather(fx);
    }
    function screenTool(what, wait) {
        if (what === "draw") { root.takeScreenshot(true, wait, true); return; }
        wpPicker.closePicker();
        root.closeOthers("");
        root.expanded = false;
        if (what === "text") tools.text(wait); else tools.pick(wait);
    }
    function takeScreenshot(region, wait, draw) {
        wpPicker.closePicker();
        root.launcherOpen = false;
        root.expanded = false;
        shots.take(region, wait, draw);
    }

    // The same again stops it
    function record(region) {
        if (recorder.active) { recorder.stop(); return; }
        if (!recorder.able) { notifs.post(Tr.t("Screen recording"), Tr.t("Failed"), Tr.f("It needs the package %1.", "gpu-screen-recorder"), "󰑊"); return; }
        wpPicker.closePicker();
        root.closeOthers("");
        root.expanded = false;
        topBar.activePopup = "";
        recorder.start(region, 450);
    }

    // quickshell ipc -p shell.qml call milkyway <function>
    IpcHandler {
        target: "milkyway"
        function greeterChanged(): void { greeterSync.look(); }
        function toggleLauncher(): void { root.toggleLauncher(); }
        function togglePower(): void { root.togglePower(); }
        function toggleNotifs(): void { root.toggleNotifPanel(); }
        function toggleQuick(): void { root.toggleQuick(); }
        function toggleGameMode(): void { gameMode.toggle(); }
        function toggleLiveWallpaper(): void { Prefs.o.wpLive = !Prefs.o.wpLive; }
        function toggleDnd(): void { Prefs.o.dnd = !Prefs.o.dnd; }
        function toggleNightShift(): void { Night.toggle(); }
        function toggleAwake(): void { Awake.toggle(); }
        function setPowerMode(m: string): void { Power.set(m); }
        function brighter(): void { Bright.step(5); }
        function darker(): void { Bright.step(-5); }
        function toggleWallpapers(): void { wpPicker.toggle(); }
        function toggleClipboard(): void { root.toggleCard("clip"); }
        function toggleShortcuts(): void { root.toggleCard("keys"); }
        function toggleEmoji(): void { root.toggleCard("emoji"); }
        function openWelcome(): void { welcome.show(); }
        function setScheme(s: string): void { if (["auto", "light", "dark"].includes(s)) Prefs.o.scheme = s; }
        function setLanguage(l: string): void { if (["hu", "en"].includes(l)) Prefs.o.lang = l; }
        function randomWallpaper(): void { wpLayer.random(22, 18); }

        function toggleSettings(): void { root.toggleSettings(); }
        function openSettingsPage(page: string): void { root.openSettings(page); }
        function openSettingsWifi(): void { root.openSettings("wifi"); }
        function openSettingsBt(): void { root.openSettings("bt"); }
        function openSettingsAudio(): void { root.openSettings("audio"); }
        function openSettingsStyle(): void { root.openSettings("style"); }
        function openSettingsAbout(): void { root.openSettings("about"); }

        function screenshotFull(): void { root.takeScreenshot(false, 0); }
        function screenshotRegion(): void { root.takeScreenshot(true, 0); }
        function screenshotDraw(): void { root.screenTool("draw", 300); }
        function readText(): void { root.screenTool("text", 300); }
        function pickColor(): void { root.screenTool("pick", 300); }
        function startTimer(minutes: int): void { Countdown.start(minutes); }
        function stopTimer(): void { Countdown.stop(); }
        function recordFull(): void { root.record(false); }
        function recordRegion(): void { root.record(true); }

        // Called by the lock screen: get the reveal ready underneath it, then play it
        function unlockPrepare(): void { lockReveal.prepare(); }
        function unlockGo(): void { lockReveal.go(); }

        // For trying things out. Weather: sun, partly, cloudy, fog, drizzle, rain, thunder, wind, snow
        function openWeather(): void { root.showWeather(""); }
        function weatherPreview(fx: string): void { root.showWeather(fx); }
        function testPulse(): void { topBar.triggerWsPulse(); }
    }

    // --- Volume display ---
    property var sink: Pipewire.defaultAudioSink
    property bool osdReady: false        // the first readings after startup aren't changes
    onSinkChanged: { root.osdReady = false; sinkSettle.restart(); }      // another device brings its own volume, nobody turned it
    Binding { target: Chime; property: "output"; value: !root.sink || !root.sink.audio ? 1 : root.sink.audio.muted ? 0 : root.sink.audio.volume }
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    Timer { id: sinkSettle; interval: 600; running: true; onTriggered: root.osdReady = true }
    Timer { id: osdHide; interval: Prefs.o.osdMs; onTriggered: root.volumeOsdVisible = false }
    function showVolume() {
        if (!Prefs.o.osd || !root.osdReady || root.expanded || wpPicker.open) return;
        root.notifVisible = false;
        root.hintVisible = false;          // turning the volume wants an answer at once
        root.hintQueue = [];
        root.volumeOsdVisible = true;
        osdHide.restart();
    }
    Connections {
        target: root.sink ? root.sink.audio : null
        function onVolumeChanged() { root.showVolume(); }
        function onMutedChanged() { root.showVolume(); }
    }

    // --- Short hints in the island; the notification list never hears of them ---
    property var hint: ({ icon: "", title: "", text: "", on: false })
    property bool hintVisible: false
    property var hintQueue: []
    function showHint(kind, icon, title, text, on, swatch) {
        if (root.expanded || wpPicker.open) return;
        // News of the same kind replaces what is still waiting, or on screen
        const h = { kind: kind, icon: icon, title: title, text: text, on: on, swatch: swatch || "" };
        if (root.hintVisible && root.hint.kind !== kind) { root.hintQueue = root.hintQueue.filter(x => x.kind !== kind).concat([h]); return; }
        root.hint = h;
        root.volumeOsdVisible = false;
        root.hintVisible = true;
        hintHide.restart();
    }
    Timer {
        id: hintHide
        interval: Prefs.o.osdMs + (root.hint.text.length > 20 ? 1000 : 0)      // a sentence takes longer to read
        onTriggered: {
            if (root.hintQueue.length === 0) { root.hintVisible = false; return; }
            root.hint = root.hintQueue[0];
            root.hintQueue = root.hintQueue.slice(1);
            restart();
        }
    }
    LockKeys {
        id: lockKeys
        enabled: Prefs.o.hintKeys || authAgent.active
        onSwitched: (key, on) => { if (Prefs.o.hintKeys && !authAgent.active) root.showHint(key, key === "caps" ? "󰪛" : "󰎠", key === "caps" ? "Caps Lock" : "Num Lock", on ? Tr.t("On") : Tr.t("Off"), on); }
    }
    AudioWatch { onSwitched: (kind, name, icon) => { Chime.play(); if (Prefs.o.hintAudio) root.showHint(kind, icon, kind === "out" ? Tr.t("Output") : Tr.t("Input"), name, true); } }
    Connections {
        target: Dnd
        function onSwitched(text, on) { if (Prefs.o.hintModes) root.showHint("dnd", on ? "󰂛" : "󰂚", Tr.t("Do not disturb"), text, on); }
    }
    Connections {
        target: Night
        function onSwitched(text, on) { if (Prefs.o.hintModes) root.showHint("night", "󰖔", "Night Shift", text, on); }
    }
    Connections { target: Awake; function onOnChanged() { root.showHint("awake", Awake.icon, Tr.t("Keep awake"), Awake.on ? Tr.t("On") : Tr.t("Off"), Awake.on); } }
    Connections { target: Power; function onSwitched(mode) { root.showHint("power", Power.icon(mode), Tr.t("Power mode"), Power.name(mode), mode !== "balanced"); } }
    Connections { target: Bright; function onStepped(pct) { root.showHint("bright", Bright.icon(pct), Tr.t("Brightness"), pct + "%", true); } }
    readonly property bool gaming: gameMode.active
    Binding { target: Theme; property: "lean"; value: root.gaming }
    Binding { target: Theme; property: "calm"; value: Prefs.o.saverCalm && Power.mode === "power-saver" }
    GameMode { id: gameMode; onSwitched: on => root.showHint("game", "󰊗", Tr.t("Game mode"), on ? Tr.t("On") : Tr.t("Off"), on) }

    // --- Services ---
    IdleWatch { gameMode: root.gaming }
    SleepLock {}
    Component.onCompleted: { Night.wake(); Dnd.wake(); Bright.look(); Power.wake(); }      // their schedules and what was saved apply from the start
    // The overview has the screen to itself: what is open under it goes
    Binding { target: Theme; property: "overview"; value: niri.overview }
    Connections {
        target: niri
        function onOverviewChanged() { if (niri.overview) { root.closeOthers(""); root.expanded = false; topBar.activePopup = ""; } }
    }
    NiriState { id: niri; onSwitched: output => { if (output === topBar.output) topBar.triggerWsPulse(); }
                onLayoutSwitched: name => root.showHint("layout", "󰌌", Tr.t("Layout"), name, true)
                onConfigFailed: Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/niri_error.py")]) }
    NotifStore {
        id: notifs
        onWithdrawn: root.notifVisible = false
        onDrawRequested: file => root.draw(file)
        onArrived: (item, critical, quiet) => {
            root.toast = item;
            if (!quiet) Chime.play();
            root.missed = critical && !root.islandFree && !root.notifPanelOpen ? item : null;
            if ((Prefs.o.dnd && !critical) || root.expanded || wpPicker.open || root.notifPanelOpen || root.card === "draw") return;
            root.volumeOsdVisible = false;
            root.notifVisible = true;
            if (!topBar.notifRead) toastHide.restart();
        }
    }
    // Something urgent that came while a panel covered the island shows up once there is room for it
    property var missed: null
    readonly property bool islandFree: !root.expanded && !root.settingsOpen && root.card === "" && !wpPicker.open && !root.notifPanelOpen && !Theme.overview
    onIslandFreeChanged: if (islandFree && missed !== null) missedT.restart()
    onNotifPanelOpenChanged: if (notifPanelOpen) missed = null        // seen in the list
    Timer {
        id: missedT
        interval: 500
        onTriggered: {
            const item = root.missed;
            if (!root.islandFree || item === null) return;
            root.missed = null;
            if (!notifs.history.some(x => x.key === item.key)) return;     // taken back meanwhile
            root.toast = item;
            notifs.activeKey = item.key;
            root.volumeOsdVisible = false;
            root.notifVisible = true;
            toastHide.restart();
        }
    }
    Timer { id: toastHide; interval: Prefs.o.notifSecs * 1000; onTriggered: root.notifVisible = false }
    // Several can come at once (a drive and its partitions), so each gets its moment in the island
    property var noticeQueue: []
    function notice(app, summary, body, icon) {
        root.noticeQueue = root.noticeQueue.concat([[app, summary, body, icon]]);
        if (!noticeGap.running) root.nextNotice();
    }
    function nextNotice() {
        if (root.noticeQueue.length === 0) return;
        const n = root.noticeQueue[0];
        root.noticeQueue = root.noticeQueue.slice(1);
        notifs.post(n[0], n[1], n[2], n[3]);
        noticeGap.restart();
    }
    Timer { id: noticeGap; interval: 1900; onTriggered: root.nextNotice() }
    Updates { id: updates; gaming: root.gaming }
    AppThemes { accent: topBar.accentRaw; accent2: topBar.accent2Raw }
    BatteryWatch { store: notifs; onLow: (name, pct) => root.notice("Bluetooth", name, Tr.f("Battery low: %1%", pct), Theme.batteryLow) }
    PowerWatch { store: notifs; onPlugged: on => root.showHint("plug", on ? "󰚥" : Theme.batteryIcon(Battery.pct), Tr.t("Battery"), (on ? Tr.t("Plugged in") : Tr.t("On battery")) + "  •  " + Battery.pct + "%", on) }
    LinkWatch { onEvent: (app, summary, body, icon) => root.notice(app, summary, body, icon) }
    ScreenSetup {
        id: screenSetup
        onAskingChanged: if (asking) { root.closeOthers(""); root.expanded = false; topBar.activePopup = ""; keepCard.activeAsync = true; }
        onFinished: (kept, error) => {
            if (kept) wpLayer.resized();
            if (error !== "") notifs.post("Monitor", Tr.t("Failed"), error, "󰍹");
        }
    }
    ClipWatch {}
    GreeterSync { id: greeterSync; onFinished: loginPage.restart() }
    Timer { id: loginPage; interval: 450; onTriggered: root.openSettings("login") }      // once the question for the password has folded up
    LazyLoader {
        id: clipCard
        ClipCard { bar: topBar; open: root.card === "clip"; onDone: root.card = ""; onGone: Qt.callLater(() => { if (root.card !== "clip") clipCard.active = false; }) }
    }
    LazyLoader {
        id: keysCard
        Shortcuts { bar: topBar; open: root.card === "keys"; onDone: root.card = ""; onGone: Qt.callLater(() => { if (root.card !== "keys") keysCard.active = false; }) }
    }
    LazyLoader {
        id: emojiCard
        EmojiCard { bar: topBar; open: root.card === "emoji"; onDone: root.card = ""; onGone: Qt.callLater(() => { if (root.card !== "emoji") emojiCard.active = false; }) }
    }
    LazyLoader {
        id: drawCard
        DrawCard {
            bar: topBar; file: root.drawFile; open: root.card === "draw"
            onDone: root.card = ""
            onGone: Qt.callLater(() => { if (root.card !== "draw") drawCard.active = false; })
            onSaved: file => shots.tell(Tr.t("Drawn on"), file)
            onFailed: notifs.post(Tr.t("Screenshot"), Tr.t("Failed"), Tr.t("The drawing could not be made."), "󰄀")
        }
    }
    LazyLoader {
        id: keepCard
        ScreenKeep {
            bar: topBar
            setup: screenSetup
            onGone: Qt.callLater(() => { if (!screenSetup.asking) keepCard.active = false; })
        }
    }
    UsbWatch { id: usbWatch; onEvent: (summary, body, icon) => { root.notice("USB", summary, body, icon); privacy.look(); } }
    PrivacyWatch { id: privacy; casts: niri.casts; recording: recorder.active }
    // It was asked for, so it shows under Do not disturb as well, only without the sound
    Connections {
        target: Countdown
        function onFinished(secs, late) { notifs.post(Tr.t("Timer"), Tr.t("Time is up"), Countdown.span(secs) + (late ? "  •  " + Tr.t("ended while the computer was away") : ""), "󰔛", true, "", secs); }
    }
    Screenshots {
        id: shots
        function tell(what, file) { notifs.post(Tr.t("Screenshot"), what, file.replace(Quickshell.env("HOME") + "/", "~/"), "󰄀", false, file); }
        onTaken: (file, region, draw) => { if (draw) root.draw(file); tell(region ? Tr.t("Region") : "PrintScreen", file); }
        onFailed: notifs.post(Tr.t("Screenshot"), Tr.t("Failed"), Tr.t("The picture could not be saved."), "")
    }

    ScreenTools {
        id: tools
        onPicked: colour => root.showHint("pick", "󰈊", colour, Tr.t("On the clipboard"), true, colour)
        onRead: (text, lines) => root.showHint("read", "󱄽", lines > 1 ? Tr.f("%1 lines on the clipboard", lines) : Tr.t("On the clipboard"), text, true)
        onNothing: root.showHint("read", "󱄽", Tr.t("Read text"), Tr.t("No text found"), false)
        onMissing: name => notifs.post(Tr.t("Read text"), name === "tesseract" ? Tr.t("Failed") : Tr.t("The language data is missing"), Tr.f("It needs the package %1.", name), "󱄽")
    }

    Recorder {
        id: recorder
        function tell(what, file) { notifs.post(Tr.t("Screen recording"), what, file.replace(Quickshell.env("HOME") + "/", "~/"), "󰑊"); }
        onSaved: (file, region, time) => tell((region ? Tr.t("Region") : Tr.t("Whole screen")) + " · " + time, file)
        onBroken: (file, time) => tell(Tr.t("Interrupted") + " · " + time, file)
        onFailed: notifs.post(Tr.t("Screen recording"), Tr.t("Failed"), Tr.t("The screen could not be recorded."), "󰑊")
    }

    // --- Wallpaper ---
    WallpaperLayer {
        id: wpLayer
        bar: topBar
        onAccentsChanged: (a, b) => { topBar.accentRaw = a; topBar.accent2Raw = b; }
    }
    WallpaperPlan { layer: wpLayer; wait: wpPicker.open || topBar.covered }
    WallpaperPicker {
        id: wpPicker
        bar: topBar
        active: wpLayer.target
        hoverAllowed: !topBar.pinned && !(root.notifPanelOpen && !notifPanel.byHover)
        onApplyRequested: (path, ox, oy) => wpLayer.apply(path, ox, oy)
        onRandomRequested: (ox, oy) => wpLayer.random(ox, oy)
        onOpened: { root.closeOthers("wallpapers"); root.expanded = false; }
    }

    // --- Bar, frame, island and the panels hanging off them ---
    TopBar {
        id: topBar
        niriState: niri
        workspaces: niri.workspaces.filter(w => topBar.output === "" || w.output === topBar.output)
        activeWindowTitle: others.length > 0 ? (niri.titles[output] || "") : niri.title
        expanded: root.expanded
        launcherOpen: root.launcherOpen
        powerMenuOpen: root.powerMenuOpen
        settingsOpen: root.settingsOpen
        settingsTab: root.settingsTab
        volumeOsdVisible: root.volumeOsdVisible
        notifVisible: root.notifVisible
        notifApp: root.toast.app
        notifSummary: root.toast.summary
        notifBody: root.toast.body
        notifIcon: root.toast.icon
        notifActions: notifs.buttons(notifs.activeKey)
        notifCount: notifs.history.length
        hintVisible: root.hintVisible
        islandBusy: root.settingsOpen || root.card !== "" || wpPicker.open || Theme.overview
        bt.onNote: (title, text) => root.notice("Bluetooth", title, text, "󰂯")
        hint: root.hint
        gameMode: gameMode.active
        recorder: recorder
        privacy: privacy.uses
        wallpaper: wpLayer
        greeterSync: greeterSync
        usb: usbWatch
        updates: updates
        screenSetup: screenSetup
        sink: root.sink
        activePlayer: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null

        onActivePopupChanged: if (activePopup !== "") { root.notifPanelOpen = false; root.quickOpen = false; }
        onToggleLauncherRequested: root.toggleLauncher()
        onScreenshotRequested: region => root.takeScreenshot(region, 450)
        onScreenToolRequested: what => root.screenTool(what, 450)
        onCloseLauncherRequested: root.launcherOpen = false
        onTogglePowerRequested: root.togglePower()
        onClosePowerRequested: root.powerMenuOpen = false
        onToggleNotifsRequested: root.toggleNotifPanel()
        onToggleQuickRequested: root.toggleQuick()
        onToggleWallpapersRequested: wpPicker.toggle()
        onCloseSettingsRequested: root.settingsOpen = false
        onOpenSettingsTabRequested: tab => root.openSettings(tab)
        onSettingsTabSelected: tab => root.settingsTab = tab
        onExternalWallpaper: path => wpLayer.external(path)
        onWorkspaceClicked: idx => niri.focusWorkspace(idx, topBar.output)
        onExpandRequested: open => {
            root.volumeOsdVisible = false;
            root.notifVisible = false;
            root.expanded = open;
        }
        onPressNotifRequested: action => notifs.press(action)
        onNotifReadChanged: if (notifRead) toastHide.stop(); else if (root.notifVisible) toastHide.restart()
        onDismissNotifRequested: { root.notifVisible = false; notifs.activate(notifs.activeKey); }   // it stays in the list
    }

    Variants { model: topBar.others; ExtraScreen { main: topBar; niriState: niri; wallpaper: wpLayer } }

    NotifPanel {
        id: notifPanel
        bar: topBar
        open: root.notifPanelOpen
        items: notifs.history
        buttonsOf: key => notifs.buttons(key)
        onPressRequested: action => notifs.press(action)
        hoverAllowed: !topBar.pinned && !(wpPicker.open && !wpPicker.byHover)
        onHoverOpenRequested: if (!root.notifPanelOpen) root.toggleNotifPanel()
        onCloseRequested: root.notifPanelOpen = false
        onRemoveRequested: key => notifs.remove(key)
        onRemoveGroupRequested: app => notifs.removeGroup(app)
        onClearRequested: notifs.clear()
        onActivateRequested: key => { if (notifs.activate(key)) root.notifPanelOpen = false; }
    }

    QuickPanel {
        bar: topBar
        game: gameMode
        recorder: recorder
        wallpaper: wpLayer
        open: root.quickOpen
        hoverAllowed: !topBar.pinned && !(wpPicker.open && !wpPicker.byHover) && !(root.notifPanelOpen && !notifPanel.byHover)
        onHoverOpenRequested: if (!root.quickOpen) root.toggleQuick()
        onCloseRequested: root.quickOpen = false
    }

    Welcome {
        id: welcome
        bar: topBar
        onOpening: { root.closeOthers("welcome"); root.expanded = false; topBar.activePopup = ""; }
    }

    AuthAgent {
        id: authAgent
        bar: topBar
        caps: lockKeys.caps
        onOpening: { root.closeOthers(""); root.expanded = false; root.notifVisible = false; root.volumeOsdVisible = false; root.hintVisible = false; topBar.activePopup = ""; }
    }

    LockReveal { id: lockReveal; bar: topBar }
}
