import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core

// The island opened: one window that morphs between the tabs, a notification, the volume display, short hints and a file on its way.
// The window never resizes, only the shape drawn inside it does.
PanelWindow {
    id: drop
    required property var bar
    property real pillWidth: 200         // width of the closed island it grows out of
    property bool pillHovered: false

    readonly property real canvasW: 860
    readonly property real canvasH: 470
    readonly property bool showsNotif: bar.notifVisible && !bar.expanded && !showsHint
    readonly property bool showsHint: bar.hintVisible && !bar.expanded     // brief, so it may go before a notification
    readonly property bool showsVolume: bar.volumeOsdVisible && !bar.expanded && !bar.notifVisible && !showsHint
    // Can take minutes, so it makes way for everything else, and for a film in full screen
    readonly property bool showsTransfer: bar.bt.transfer !== null && !bar.islandBusy && !bar.covered && !bar.expanded && !bar.notifVisible && !showsVolume && !showsHint
    readonly property bool wanted: bar.expanded || showsNotif || showsVolume || showsHint || showsTransfer
    readonly property bool ticking: content.ticking
    // The mouse moved over the notification: it waits. One that merely happens to be there doesn't count.
    property bool reading: false
    onShowsNotifChanged: reading = false

    readonly property real targetW: bar.expanded ? content.implicitWidth : showsNotif ? toast.implicitWidth
        : showsVolume ? Math.max(220, volume.implicitWidth + 44) : showsHint ? Math.max(220, hint.implicitWidth + 48)
        : showsTransfer ? transfer.implicitWidth + 44 : pillWidth
    readonly property real targetH: bar.expanded ? content.implicitHeight : (showsNotif ? toast.implicitHeight : (showsVolume || showsHint || showsTransfer ? 42 : 0))
    readonly property real dropW: widthM.value
    readonly property real dropH: heightM.value
    // A hint of overshoot on the way out, a clean landing on the way back
    Morph { id: widthM; to: drop.targetW; epsilon: 0.05; response: drop.wanted ? 0.44 : 0.36; damping: drop.wanted ? 0.84 : 1.0 }
    Morph { id: heightM; to: drop.targetH; epsilon: 0.05; response: drop.wanted ? 0.48 : 0.34; damping: drop.wanted ? 0.84 : 1.0 }

    readonly property var shape: {
        const dh = Math.max(0, dropH), side = bar.frameW + bar.innerR;
        const dw = Math.max(120, Math.min(dropW, Math.max(120, Math.min(canvasW - 140, bar.width - 2 * (side + 30)))));
        const room = Math.max(0, (bar.width / 2 - dw / 2 - side) * 0.8);
        return { dw: dw, dh: dh, fillet: dh > 0.5 ? Math.min(20, dh * 0.5, room) : 0, corner: dh > 0.5 ? Math.min(22, dh * 0.45, dw * 0.25) : 0 };
    }

    function showWeather(fx) { content.currentTab = 3; content.weatherPreview = fx; }

    // --- Opening and closing on hover. Bar and panel are two windows, so both count as "inside". ---
    readonly property bool hovered: pillHovered || (bar.expanded && hitHover.hovered)
    onHoveredChanged: {
        if (hovered) {
            closeTimer.stop();
            if (Prefs.o.islandHover && !bar.expanded) openTimer.restart();
        } else {
            openTimer.stop();
            if (bar.expanded) closeIn(220);
        }
    }
    function closeIn(ms) { closeTimer.interval = ms; closeTimer.restart(); }
    Connections {
        target: drop.bar
        function onExpandedChanged() {
            if (!drop.bar.expanded) return;
            const t = Prefs.o.islandTab;         // -1 keeps the last tab, 9 picks Media while something plays
            if (t >= 0) content.currentTab = t === 9 ? (drop.bar.playing ? 1 : 0) : t;
            if (!drop.hovered) drop.closeIn(4000);    // opened by a command and nobody came to look
        }
    }
    Timer { id: openTimer; interval: Theme.hoverMs + Prefs.o.hoverWait; onTriggered: if (drop.hovered) drop.bar.expandRequested(true) }
    Timer { id: closeTimer; onTriggered: if (!drop.hovered) drop.bar.expandRequested(false) }

    screen: bar.screen
    visible: bar.alive
    anchors { top: true }
    margins { top: bar.barH - bar.dropTopOffset }
    implicitWidth: canvasW
    implicitHeight: canvasH
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: hit }

    MorphSurface {
        anchors.fill: parent
        bar: drop.bar
        sx: (drop.bar.scrW - drop.canvasW) / 2
        sy: drop.bar.barH - drop.bar.dropTopOffset
        edgeTop: drop.bar.dropTopOffset
        box: Qt.rect(width / 2 - drop.shape.dw / 2, -300, drop.shape.dw, 300 + drop.bar.dropTopOffset + drop.shape.dh)
        fillet: drop.shape.fillet
        corner: drop.shape.corner
        amount: Math.min(1, Math.max(0, (drop.shape.dh - 0.5) / 20))
        pulse: drop.bar.wsPulse
    }

    Item {
        id: hit
        readonly property bool any: drop.dropH > 0.5
        y: drop.bar.dropTopOffset
        anchors.horizontalCenter: parent.horizontalCenter
        width: any ? drop.shape.dw : 0
        height: any ? Math.min(drop.dropH, drop.canvasH - drop.bar.dropTopOffset - 8) : 0
        clip: true
        HoverHandler { id: hitHover; onPointChanged: if (hovered && drop.showsNotif) drop.reading = true; onHoveredChanged: if (!hovered) drop.reading = false }
        MouseArea { anchors.fill: parent; onClicked: if (drop.showsNotif) drop.bar.dismissNotifRequested() }

        IslandToast { id: toast; anchors.fill: parent; bar: drop.bar; shown: drop.showsNotif }
        IslandVolume { id: volume; anchors.centerIn: parent; bar: drop.bar; shown: drop.showsVolume }
        IslandHint { id: hint; anchors.centerIn: parent; bar: drop.bar; shown: drop.showsHint }
        IslandTransfer { id: transfer; anchors.centerIn: parent; bar: drop.bar; shown: drop.showsTransfer }
        IslandContent {
            id: content
            bar: drop.bar
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth             // fixed, so nothing reflows while it opens
            height: implicitHeight
            // Unfolds together with the panel
            readonly property real grow: Math.max(0, Math.min(1, drop.dropH / Math.max(1, implicitHeight)))
            property real shown: drop.bar.expanded ? 1 : 0
            Behavior on shown { NumberAnimation { duration: Theme.ms(170); easing.type: Easing.OutCubic } }
            opacity: shown * Math.max(0, Math.min(1, (grow - 0.25) / 0.6))
            visible: shown > 0.01
            scale: 0.95 + 0.05 * grow
            transformOrigin: Item.Top
        }
    }
}
