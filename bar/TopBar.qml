import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import qs.components
import qs.core
import qs.frame
import qs.island
import qs.launcher
import qs.popups
import qs.services
import qs.settings

// The 36 px bar at the top, and the object every other panel reads its geometry and colours from.
// The frame, the island and the drawers are separate windows so nothing ever covers the middle of the screen.
PanelWindow {
    id: bar

    // --- The main screen: the one chosen in Settings, or else the first ---
    readonly property var all: Quickshell.screens.filter(s => s.name !== "")      // Qt puts in a nameless one when there is none
    screen: all.find(s => s.name === Prefs.o.mainScreen) || all[0] || null
    readonly property var others: all.filter(s => bar.screen && s.name !== bar.screen.name)
    readonly property string output: bar.screen ? bar.screen.name : ""
    readonly property bool plain: false          // ExtraBar is the plain one
    readonly property var pics: Theme
    // When a screen goes, the compositor closes everything on it for good, so we have to come back by ourselves:
    // on another screen, or on the same one once it returns. Some monitors unplug themselves just by going to sleep.
    property bool alive: true
    visible: alive
    onAllChanged: comeBack.restart()
    Timer {
        id: comeBack
        interval: 150
        onTriggered: {
            if (!bar.alive) bar.alive = true;
            else if (bar.all.length > 0 && !bar.backingWindowVisible) { bar.alive = false; restart(); }
        }
    }

    // --- Fed by shell.qml ---
    property var workspaces: []
    property var niriState: null         // NiriState, for the windows in the launcher
    property string activeWindowTitle: ""
    property bool expanded: false
    property bool launcherOpen: false
    property bool powerMenuOpen: false
    property bool settingsOpen: false
    property string settingsTab: "wifi"
    property bool volumeOsdVisible: false
    property bool notifVisible: false
    property string notifApp: ""
    property string notifSummary: ""
    property string notifBody: ""
    property string notifIcon: ""
    property var notifActions: []
    property int notifCount: 0
    property bool hintVisible: false
    property bool islandBusy: false      // something else hangs where the island opens
    property var hint: ({ icon: "", title: "", text: "", on: false })
    property bool gameMode: false
    property var recorder: null          // Recorder
    property var wallpaper: null         // WallpaperLayer
    property var privacy: []             // who listens, films or watches: [{ kind, names }]
    property var greeterSync: null       // GreeterSync
    property var usb: null               // UsbWatch
    property var updates: null           // Updates
    property var screenSetup: null       // ScreenSetup
    property var sink: null
    property var activePlayer: null

    signal toggleLauncherRequested()
    signal closeLauncherRequested()          // leaves an island that opened meanwhile alone
    signal togglePowerRequested()
    signal closePowerRequested()
    signal toggleNotifsRequested()
    signal toggleQuickRequested()
    signal toggleWallpapersRequested()
    signal closeSettingsRequested()
    signal settingsTabSelected(string tab)
    signal openSettingsTabRequested(string tab)
    signal expandRequested(bool open)
    signal dismissNotifRequested()
    signal pressNotifRequested(var action)
    readonly property alias notifRead: island.reading
    signal screenshotRequested(bool region)
    signal screenToolRequested(string what)     // "draw", "text" or "pick"
    signal workspaceClicked(int idx)
    signal externalWallpaper(string path)

    function focusLauncher() { launcherDrawer.focusLauncher(); }
    function showWeather(fx) { island.showWeather(fx); }
    function triggerWsPulse() { if (Prefs.o.wsPulse && !Theme.lean) wsPulseAnim.restart(); }
    function cssRgba(c, a) { return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + a + ")"; }
    function alphaColor(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    // --- Geometry ---
    readonly property int barH: 36
    readonly property int frameW: 8
    readonly property real innerR: 14
    readonly property int shadowReach: 40       // how far the shadow of frame and panels goes; the picture in assets is made for this
    readonly property real tabReach: 6          // the notification tab has less room
    readonly property real dropTopOffset: 4     // how far the drop-down windows reach up under the bar
    readonly property real scrW: bar.screen ? bar.screen.width : 2560
    readonly property real scrH: bar.screen ? bar.screen.height : 1080

    // --- Colours ---
    readonly property real frameA: easedOpacity
    property real easedOpacity: Theme.glassNow
    Behavior on easedOpacity { NumberAnimation { duration: Theme.ms(240); easing.type: Easing.OutCubic } }
    readonly property color frameColor: Theme.glass(bar.frameA)
    readonly property string frameFillCss: bar.cssRgba(bar.frameColor, bar.frameColor.a.toFixed(3))
    readonly property real frameBorderW: 1
    readonly property real frameBorderHalf: frameBorderW / 2
    readonly property color frameBorderColor: Qt.rgba(1 - Theme.day, 1 - Theme.day, 1 - Theme.day, 0.03 + 0.03 * Theme.day)
    readonly property string frameBorderCss: bar.cssRgba(bar.frameBorderColor, bar.frameBorderColor.a.toFixed(3))

    // Picked from the wallpaper, unless the user pinned a pair in Settings
    property color accentRaw: "#C07BFF"
    property color accent2Raw: "#7BA8FF"
    property color accentColor: Theme.readable(accentRaw)       // same hue, but legible in the current theme
    property color accent2Color: Theme.readable(accent2Raw)
    property bool accentFixed: false
    property bool accentReady: false            // don't fade in from the defaults on startup
    Behavior on accentColor { enabled: bar.accentReady; ColorAnimation { duration: Theme.wpColorMs; easing.type: Easing.InOutSine } }
    Behavior on accent2Color { enabled: bar.accentReady; ColorAnimation { duration: Theme.wpColorMs; easing.type: Easing.InOutSine } }
    Binding { target: Theme; property: "accent"; value: bar.accentColor }
    StyleWatcher { bar: bar }

    onFrameColorChanged: repaintFrame()
    onAccentColorChanged: repaintFrame()
    onAccent2ColorChanged: repaintFrame()
    onWsPulseChanged: background.repaint()
    onWidthChanged: background.repaint()
    function repaintFrame() { background.repaint(); leftSide.repaint(); rightSide.repaint(); }

    // --- Panels that hang off the bar ---
    property alias popups: popups
    property alias activePopup: popups.kind
    property alias popupAnchorX: popups.anchorX
    property alias popupOpenedByHover: popups.byHover
    PopupState {
        id: popups
        held: statusPopup.busy
        onOpening: if (bar.powerMenuOpen) bar.closePowerRequested()
    }

    HoverDrawer {
        id: launcherHover
        buttonHovered: leftSection.logoHovered
        drawerHovered: launcherDrawer.hovered
        open: bar.launcherOpen
        enabled: Prefs.o.edgeLauncher
        onOpenRequested: bar.toggleLauncherRequested()
        onCloseRequested: bar.closeLauncherRequested()
    }
    HoverDrawer {
        id: powerHover
        buttonHovered: rightSection.powerHovered
        drawerHovered: powerDrawer.hovered
        open: bar.powerMenuOpen
        enabled: Prefs.o.edgePower
        onOpenRequested: bar.togglePowerRequested()
        onCloseRequested: bar.closePowerRequested()
    }
    readonly property bool powerByHover: powerHover.byHover
    // Something opened on purpose isn't pushed aside by a pointer that touches an edge; what opened by itself is
    readonly property bool pinned: settingsOpen || (launcherOpen && !launcherHover.byHover) || (powerMenuOpen && !powerHover.byHover)
                                   || (activePopup !== "" && (!popups.byHover || popups.held))
    // The power menu and the capsule its button sits in are one sunken shape
    readonly property alias powerCapsule: rightSection.system
    readonly property bool powerJoined: Prefs.o.capSunk && Prefs.o.capSystem && powerCapsule.width >= 100
    readonly property vector4d powerWell: powerDrawer.well
    onLauncherOpenChanged: if (launcherOpen) activePopup = ""
    onPowerMenuOpenChanged: if (powerMenuOpen) activePopup = ""

    // An app that quits takes its open tray menu with it
    property QtObject trayPending: null
    property int trayUid: 0
    Connections {
        target: SystemTray.items
        function onValuesChanged() {
            if (bar.activePopup.startsWith("tray:") && !SystemTray.items.values.includes(statusPopup.trayItem)) bar.activePopup = "";
        }
    }

    // The USB panel goes when the last drive does
    readonly property bool usbShown: usb !== null && usb.present
    onUsbShownChanged: if (!usbShown && activePopup === "usb") activePopup = ""
    readonly property bool updatesShown: updates !== null && updates.shown
    onUpdatesShownChanged: if (!updatesShown && activePopup === "updates") activePopup = ""

    Binding { target: Bright; property: "output"; value: bar.output }
    readonly property bool brightShown: Bright.main !== ""
    onBrightShownChanged: if (!brightShown && activePopup === "bright") activePopup = ""

    readonly property bool batteryShown: Battery.there
    onBatteryShownChanged: if (!batteryShown && activePopup === "battery") activePopup = ""

    // --- Media: the label stays around for a moment after pausing, so playback can be resumed from it ---
    readonly property bool playing: activePlayer !== null && activePlayer.isPlaying
    property bool mediaLinger: false
    readonly property bool mediaShown: activePlayer !== null && (playing || mediaLinger || activePopup === "media")
    onPlayingChanged: { mediaLinger = true; if (playing) lingerTimer.stop(); else lingerTimer.restart(); }
    onMediaShownChanged: if (!mediaShown && activePopup === "media") activePopup = ""
    Timer { id: lingerTimer; interval: 12000; onTriggered: bar.mediaLinger = false }

    readonly property var vizLevels: pill.vizLevels
    readonly property bool covered: ticker.covered
    function tick(dt) { rightSection.step(dt); pill.step(dt); }
    BarTicker {
        id: ticker
        window: bar.contentItem
        playing: bar.playing
        running: bar.playing && !Theme.lean && !island.ticking && (Prefs.o.barMedia || Prefs.o.viz)    // the open island keeps time for us
        onTick: dt => bar.tick(dt)
    }

    readonly property bool btConnected: Bluetooth.devices.values.some(d => d.connected)
    readonly property string currentTime: timeAt(0)
    // With the date as set, with the short one, or without
    function timeAt(d) { return (Prefs.o.clockDate && d < 2 ? (Prefs.o.clockLong && d === 0 ? When.compact(clock.date) : When.brief(clock.date)) + "  " : "") + When.time(clock.date); }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // --- Workspace switch: a short glow under the bar ---
    property real wsPulse: 0
    property int _lastWsId: -1
    onWorkspacesChanged: {
        const cur = workspaces.find(w => w.is_focused || w.is_active);
        if (!cur || cur.id === _lastWsId) return;
        if (_lastWsId !== -1) triggerWsPulse();
        _lastWsId = cur.id;
    }
    SequentialAnimation {
        id: wsPulseAnim
        NumberAnimation { target: bar; property: "wsPulse"; from: 0; to: 1; duration: Theme.ms(90); easing.type: Easing.OutQuad }
        NumberAnimation { target: bar; property: "wsPulse"; from: 1; to: 0; duration: Theme.ms(420); easing.type: Easing.OutCubic }
    }

    // --- The window itself ---
    anchors { top: true; left: true; right: true }
    implicitHeight: barH
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "milkyway-topbar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // The bar is always visible, so it bakes the blurred wallpapers for every glass surface
    GlassSlot { index: 0; screenW: bar.scrW; screenH: bar.scrH }
    GlassSlot { index: 1; screenW: bar.scrW; screenH: bar.scrH }

    BarBackground { id: background; anchors.fill: parent; bar: bar.self; flat: island.dropH <= 1.5 }

    Item {
        width: parent.width
        height: bar.barH
        LeftSection { id: leftSection; bar: bar.self; launcherMoving: launcherDrawer.moving }
        IslandPill { id: pill; bar: bar.self; island: island; anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: fit.shift }
        RightSection { id: rightSection; bar: bar.self; anchors.right: parent.right }
    }

    readonly property alias fit: fit
    BarFit { id: fit; bar: bar.self; left: leftSection; pill: pill; right: rightSection }

    // --- Everything else that belongs to the bar but lives in its own window ---
    readonly property var self: bar            // for children whose own property is also called "bar"
    property bool notifPanelShown: false         // set by NotifPanel; hides the tab it grew out of
    property bool quickPanelShown: false         // the same for QuickPanel
    property bool wallpapersShown: false         // and for WallpaperPicker
    readonly property real notifTabOut: 8        // how far the tab sticks out of the frame
    readonly property real notifTabH: 44
    readonly property real cornerGap: innerR + 13        // from the corner of the frame to a tab beside it, so that its curve stays whole
    readonly property bool rightEdgeHovered: rightSide.edgeHovered
    property bool quickEmpty: false              // every quick switch was taken out in Settings
    readonly property bool quickHovered: bottomSide.quickHovered
    readonly property bool wallpapersHovered: leftSide.edgeHovered
    FrameSide { id: leftSide; bar: bar.self }
    FrameSide { id: rightSide; bar: bar.self; right: true }
    FrameBottom { id: bottomSide; bar: bar.self }

    IslandDrop { id: island; bar: bar.self; pillWidth: pill.closedW; pillHovered: pill.hovered }
    LauncherDrawer { id: launcherDrawer; bar: bar.self }
    PowerDrawer { id: powerDrawer; bar: bar.self }
    StatusPopup { id: statusPopup; bar: bar.self }
    SettingsPanel { bar: bar.self }

    IdleInhibitor { window: bar; enabled: Awake.on }

    property alias bt: btAgent
    BtAgent {
        id: btAgent
        readonly property bool onScreen: bar.activePopup === "bt" || (bar.settingsOpen && bar.settingsTab === "bt")
        script: Quickshell.shellPath("scripts/bt_agent.py")
        // A pairing question brings up the Bluetooth panel by itself
        onAttentionChanged: if (attention && !onScreen) bar.popups.show("bt", rightSection.btCenter(), true)
        onResult: (ok, text) => { if (!onScreen) Quickshell.execDetached(["notify-send", "-a", "Bluetooth", "Bluetooth", text]); }
    }
}
