import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Wayland
import qs.components
import qs.core
import qs.frame

// Quick switches, growing out of the bottom edge into the right corner: Bluetooth, Wi-Fi, game mode, the live wallpaper, screenshots
// and recording the screen.
// Above them, in one trough, the power modes. Icons only, up to three beside each other in two rows; Settings decides which of them are there.
// The last two turn the page: back, whole screen, area, and for a screenshot an area to draw on, the text of an area and the colour of a point; for a recording also with sound and with microphone. While it records, its button stops it.
PanelWindow {
    id: win

    required property var bar
    required property var game            // GameMode
    required property var wallpaper       // WallpaperLayer
    required property var recorder        // Recorder
    property string page: ""             // "", "shot" or "rec"
    property bool open: false
    property bool byHover: false
    property bool hoverAllowed: true
    signal hoverOpenRequested()
    signal closeRequested()

    readonly property var actions: win.page === "shot" ? [
        { key: "back", icon: "󰁍", on: false, able: true },
        { key: "shotFull", icon: "󰍹", on: false, able: true },
        { key: "shotRegion", icon: "󰆞", on: false, able: true },
        { key: "draw", icon: "󰏫", on: false, able: true },
        { key: "text", icon: "󱄽", on: false, able: true },
        { key: "pick", icon: "󰈊", on: false, able: true }
    ] : win.page === "rec" ? [
        { key: "back", icon: "󰁍", on: false, able: true },
        { key: "recFull", icon: "󰍹", on: false, able: !win.recorder.busy },
        { key: "recRegion", icon: "󰆞", on: false, able: !win.recorder.busy },
        { key: "recSound", icon: Prefs.o.recSound ? "󰕾" : "󰖁", on: Prefs.o.recSound, able: true },
        { key: "recMic", icon: Prefs.o.recMic ? "󰍬" : "󰍭", on: Prefs.o.recMic, able: true }
    ] : [
        { key: "bt", shown: Prefs.o.quickBt, icon: win.adapter && win.adapter.enabled ? "󰂯" : "󰂲", on: win.adapter !== null && win.adapter.enabled, able: win.adapter !== null },
        { key: "wifi", shown: Prefs.o.quickWifi, icon: Networking.wifiEnabled ? "󰤨" : "󰤭", on: Networking.wifiEnabled, able: Networking.wifiHardwareEnabled },
        { key: "game", shown: Prefs.o.quickGame, icon: "󰊗", on: win.game.active, able: true },
        { key: "live", shown: Prefs.o.quickLive, icon: win.liveOn ? "󰕧" : "󰕨", on: win.liveOn, able: win.wallpaper.film && !win.game.active },
        { key: "shot", shown: Prefs.o.quickShot, icon: "󰄀", on: false, able: true },
        // A recording can always be stopped here
        { key: "rec", shown: win.recorder.active || (win.recorder.able && Prefs.o.quickRec), icon: win.recorder.active ? "󰓛" : "󰑊", on: win.recorder.active, able: win.recorder.active || !win.recorder.busy }
    ].filter(a => a.shown)
    Binding { target: win.bar; property: "quickEmpty"; value: win.page === "" && win.actions.length === 0 && !win.modes }
    readonly property bool modes: win.page === "" && Power.able && Prefs.o.quickPower
    readonly property real modesH: win.modes ? 50 : 0
    readonly property bool liveOn: win.wallpaper.film && win.wallpaper.filmWanted
    readonly property var adapter: Bluetooth.defaultAdapter
    function press(key) {
        if (key === "bt") win.adapter.enabled = !win.adapter.enabled;
        else if (key === "wifi") Networking.wifiEnabled = !Networking.wifiEnabled;
        else if (key === "live") Prefs.o.wpLive = !Prefs.o.wpLive;
        else if (key === "rec") { if (win.recorder.active) win.recorder.stop(); else win.page = "rec"; }
        else if (key === "shot") win.page = "shot";
        else if (key === "back") win.page = "";
        else if (key === "recSound") Prefs.o.recSound = !Prefs.o.recSound;
        else if (key === "recMic") Prefs.o.recMic = !Prefs.o.recMic;
        else if (key === "shotFull" || key === "shotRegion") { win.closeRequested(); win.bar.screenshotRequested(key === "shotRegion"); }
        else if (key === "draw" || key === "text" || key === "pick") { win.closeRequested(); win.bar.screenToolRequested(key); }
        else if (key === "recFull" || key === "recRegion") { win.closeRequested(); win.recorder.start(key === "recRegion", 450); }
        else win.game.toggle();
    }

    screen: win.bar.screen
    visible: win.open || win.p > 0
    anchors { bottom: true; right: true }
    implicitWidth: win.sizeOf(3) + 80
    implicitHeight: win.sizeOf(2) + 50 + 60
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-quick"
    WlrLayershell.keyboardFocus: win.open && !win.byHover ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property int count: win.actions.length
    readonly property int across: win.count === 4 ? 2 : Math.max(win.modes ? 2 : 1, Math.min(3, win.count))
    function sizeOf(n) { return 18 + 66 * n; }
    property real targetW: win.sizeOf(win.across)
    property real targetH: win.sizeOf(Math.max(win.modes ? 0 : 1, win.rows)) + win.modesH
    readonly property int rows: Math.ceil(win.count / win.across)
    Behavior on targetW { enabled: win.open; NumberAnimation { duration: Theme.ms(260); easing.type: Easing.OutCubic } }
    Behavior on targetH { enabled: win.open; NumberAnimation { duration: Theme.ms(260); easing.type: Easing.OutCubic } }
    readonly property bool tabbed: Prefs.o.quickTab       // without the tab it comes out of the bare frame at the same place
    readonly property real restH: win.tabbed ? win.bar.notifTabOut : 0
    Binding { target: win.bar; property: "quickPanelShown"; value: win.p > 0.003 }
    Morph { id: openM; to: win.open && win.backingWindowVisible ? 1.0 : 0.0; response: to > 0 ? 0.46 : 0.36; damping: to > 0 ? 0.84 : 1.0 }
    readonly property real p: Math.max(0, openM.value)
    readonly property real q: win.p < 1 ? win.p * (2 - win.p) : win.p          // width leads, height follows
    readonly property real rx: win.width - win.bar.frameW
    readonly property real tabRight: win.rx - win.bar.cornerGap
    readonly property real tabX: win.tabRight - win.bar.notifTabH / 2
    readonly property real botY: win.height - win.bar.frameW

    // From the tab (which stands a little beside the corner) to a panel that rests on the right edge too
    readonly property real leftX: win.tabRight - win.bar.notifTabH + (win.rx - win.targetW - win.tabRight + win.bar.notifTabH) * win.q
    readonly property real rightX: win.tabRight + 60 * Math.min(1, win.p * 3)
    readonly property real dh: win.restH + (win.targetH - win.restH) * win.p

    mask: Region {
        x: win.rx - win.targetW
        y: win.botY - win.targetH
        width: win.open ? win.targetW + win.bar.frameW : 0
        height: win.open ? win.targetH + win.bar.frameW : 0
    }

    // --- Opening from the edge. The frame is below fullscreen windows, so it won't open over a game. ---
    readonly property bool atEdge: win.bar.quickHovered
    readonly property bool inside: panelHover.hovered || win.atEdge
    onInsideChanged: if (inside) leaveTimer.stop(); else if (win.open && win.byHover) leaveTimer.restart()
    EdgeOpen {
        enabled: Prefs.o.edgeQuick
        atEdge: win.atEdge; allowed: win.hoverAllowed; open: win.open
        overEdge: panelHover.hovered && panelHover.point.position.y >= win.botY - win.restH && Math.abs(panelHover.point.position.x - win.tabX) <= 38
        onOpenRequested: { win.byHover = true; win.hoverOpenRequested(); }
    }
    Timer { id: leaveTimer; interval: 500; onTriggered: if (!win.inside && win.byHover) win.closeRequested() }
    HoverHandler { id: panelHover }
    onOpenChanged: if (!open) { win.byHover = false; leaveTimer.stop(); } else { win.page = ""; win.recorder.look(); keys.forceActiveFocus(); }

    FocusScope { id: keys; focus: true; Keys.onEscapePressed: win.closeRequested() }

    MorphSurface {
        anchors.fill: parent
        bar: win.bar
        sx: win.bar.scrW - win.width
        sy: win.bar.scrH - win.height
        edgeRight: win.rx
        edgeBottom: win.botY
        box: Qt.rect(win.leftX, win.botY - win.dh, win.rightX - win.leftX, win.dh + 300)
        fillet: Math.min(7 + 11 * Math.min(1, win.p * 3), win.tabbed ? 18 : win.dh * 0.45)
        corner: Math.min(8 + 10 * Math.min(1, win.p * 3), win.tabbed ? 18 : win.dh * 0.45)
        amount: win.tabbed ? 1 : Math.min(1, win.dh / 12)
        reach: win.tabbed ? win.bar.tabReach + (win.bar.shadowReach - win.bar.tabReach) * Math.min(1, win.p * 4) : win.bar.shadowReach
    }

    // Fades out where the buttons take over
    QuickIcon {
        visible: opacity > 0
        scale: win.tabbed ? 1 : 0.7
        opacity: 1 - Math.min(1, win.p * 4)
        x: win.tabX - width / 2
        y: win.botY - win.dh + (win.bar.frameW + win.restH - height) / 2
        bar: win.bar
        lit: true
    }

    Item {
        x: win.leftX; y: win.botY - win.dh
        width: win.rx - win.leftX; height: win.dh
        clip: true
        PowerModes {
            visible: win.modes
            enabled: win.open
            anchors.right: parent.right; anchors.rightMargin: 12
            anchors.bottom: parent.bottom; anchors.bottomMargin: 12 + 66 * win.rows
            width: win.sizeOf(win.across) - 24
            bar: win.bar
            opacity: Math.max(0, Math.min(1, (win.p - 0.45) / 0.5))
        }
        Grid {
            columns: win.across
            anchors.right: parent.right; anchors.rightMargin: 12
            anchors.bottom: parent.bottom; anchors.bottomMargin: 12
            spacing: 6
            opacity: Math.max(0, Math.min(1, (win.p - 0.45) / 0.5))
            Repeater {
                model: win.count
                QuickButton {
                    required property int index
                    readonly property var act: win.actions[index]
                    bar: win.bar; icon: act.icon; on: act.on; enabled: act.able && win.open
                    dim: !act.able
                    onClicked: win.press(act.key)
                }
            }
        }
    }
}
