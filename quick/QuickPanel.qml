import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Wayland
import qs.components
import qs.core
import qs.frame

// Quick switches, growing out of the bottom right corner: Bluetooth, Wi-Fi, game mode and the live wallpaper. Icons only.
PanelWindow {
    id: win

    required property var bar
    required property var game            // GameMode
    required property var wallpaper       // WallpaperLayer
    property bool open: false
    property bool byHover: false
    property bool hoverAllowed: true
    signal hoverOpenRequested()
    signal closeRequested()

    readonly property var actions: [
        { key: "bt", icon: win.adapter && win.adapter.enabled ? "󰂯" : "󰂲", on: win.adapter !== null && win.adapter.enabled, able: win.adapter !== null },
        { key: "wifi", icon: Networking.wifiEnabled ? "󰤨" : "󰤭", on: Networking.wifiEnabled, able: Networking.wifiHardwareEnabled },
        { key: "game", icon: "󰊗", on: win.game.active, able: true },
        { key: "live", icon: win.liveOn ? "󰕧" : "󰕨", on: win.liveOn, able: win.wallpaper.film && !win.game.active }
    ]
    readonly property bool liveOn: win.wallpaper.film && win.wallpaper.filmWanted
    readonly property var adapter: Bluetooth.defaultAdapter
    function press(key) {
        if (key === "bt") win.adapter.enabled = !win.adapter.enabled;
        else if (key === "wifi") Networking.wifiEnabled = !Networking.wifiEnabled;
        else if (key === "live") Prefs.o.wpLive = !Prefs.o.wpLive;
        else win.game.toggle();
    }

    screen: win.bar.screen
    visible: win.open || win.p > 0
    anchors { bottom: true; right: true }
    implicitWidth: win.targetW + 60
    implicitHeight: win.targetH + 70
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-quick"
    WlrLayershell.keyboardFocus: win.open && !win.byHover ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property real targetW: 84
    readonly property real targetH: 18 + 66 * win.actions.length
    readonly property bool tabbed: Prefs.o.quickTab
    Binding { target: win.bar; property: "quickPanelShown"; value: win.tabbed && win.p > 0.003 }
    Morph { id: openM; to: win.open && win.backingWindowVisible ? 1.0 : 0.0; response: to > 0 ? 0.46 : 0.36; damping: to > 0 ? 0.84 : 1.0 }
    readonly property real p: Math.max(0, openM.value)
    readonly property real q: win.p < 1 ? win.p * (2 - win.p) : win.p          // height leads, width follows
    readonly property real rx: win.width - win.bar.frameW
    readonly property real botY: win.height - win.bar.frameW

    // From the tab (which floats a little above the corner) to a panel that rests on the bottom edge
    readonly property real tabBottom: win.height - win.bar.frameW - win.bar.innerR + 12 - (76 - win.bar.notifTabH) / 2
    readonly property real dw: win.tabbed ? win.bar.notifTabOut + (win.targetW - win.bar.notifTabOut) * win.p : win.bar.innerR + (win.targetW - win.bar.innerR) * win.p
    readonly property real topY: win.tabbed ? (win.tabBottom - win.bar.notifTabH) + (win.botY - win.targetH - win.tabBottom + win.bar.notifTabH) * win.q : win.botY - win.targetH * win.p
    readonly property real bottomY: win.tabbed ? win.tabBottom + 60 * Math.min(1, win.p * 3) : win.botY + 60

    mask: Region {
        x: win.rx - win.targetW
        y: win.botY - win.targetH
        width: win.open ? win.targetW + win.bar.frameW : 0
        height: win.open ? win.targetH + win.bar.frameW : 0
    }

    // --- Opening from the corner. The frame is below fullscreen windows, so it won't open over a game. ---
    readonly property bool atEdge: win.bar.quickHovered
    readonly property bool inside: panelHover.hovered || win.atEdge
    onInsideChanged: if (inside) leaveTimer.stop(); else if (win.open && win.byHover) leaveTimer.restart()
    onAtEdgeChanged: if (Prefs.o.edgeQuick && atEdge && !win.open && win.p < 0.05) edgeTimer.restart(); else edgeTimer.stop()
    Timer { id: edgeTimer; interval: 110 + Prefs.o.hoverWait; onTriggered: if (win.atEdge && !win.open && win.hoverAllowed) { win.byHover = true; win.hoverOpenRequested(); } }
    Timer { id: leaveTimer; interval: 500; onTriggered: if (!win.inside && win.byHover) win.closeRequested() }
    HoverHandler { id: panelHover }
    onOpenChanged: if (!open) { win.byHover = false; leaveTimer.stop(); } else keys.forceActiveFocus()

    FocusScope { id: keys; focus: true; Keys.onEscapePressed: win.closeRequested() }

    MorphSurface {
        anchors.fill: parent
        bar: win.bar
        sx: win.bar.scrW - win.width
        sy: win.bar.scrH - win.height
        edgeRight: win.rx
        edgeBottom: win.botY
        box: Qt.rect(win.rx - win.dw, win.topY, win.dw + 300, win.bottomY - win.topY)
        fillet: win.tabbed ? 7 + 11 * Math.min(1, win.p * 3) : Math.min(18, win.dw * 0.45, win.targetH * win.p * 0.45)
        corner: win.tabbed ? 8 + 10 * Math.min(1, win.p * 3) : Math.min(18, win.dw * 0.45, win.targetH * win.p * 0.45)
        amount: win.tabbed ? 1 : Math.min(1, win.p * 10)
        reach: win.tabbed ? win.bar.tabReach + (win.bar.shadowReach - win.bar.tabReach) * Math.min(1, win.p * 4) : win.bar.shadowReach
    }

    // Fades out where the buttons take over
    QuickIcon {
        visible: win.tabbed && opacity > 0
        opacity: 1 - Math.min(1, win.p * 4)
        x: win.rx - win.dw + (win.bar.frameW + win.bar.notifTabOut - width) / 2
        y: win.tabBottom - win.bar.notifTabH / 2 - height / 2
        bar: win.bar
        lit: true
    }

    Item {
        x: win.rx - win.dw; y: win.topY
        width: win.dw; height: Math.max(0, win.botY - win.topY)
        clip: true
        Column {
            anchors.right: parent.right; anchors.rightMargin: 12
            anchors.bottom: parent.bottom; anchors.bottomMargin: 12
            spacing: 6
            opacity: Math.max(0, Math.min(1, (win.p - 0.45) / 0.5))
            Repeater {
                model: win.actions.length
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
