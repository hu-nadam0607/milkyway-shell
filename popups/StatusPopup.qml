import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.connect
import qs.core
import qs.services

// The panel that drops from a bar icon: media, volume, brightness, battery, Wi-Fi, Bluetooth, USB drives, updates or an app's tray menu.
// One window for all of them; it slides and resizes from one icon to the next.
PanelWindow {
    id: pop
    required property var bar

    readonly property string mode: bar.activePopup
    readonly property bool isOpen: mode !== ""
    property string shownMode: "wifi"          // keeps the last content on screen while closing
    readonly property bool trayMode: shownMode.startsWith("tray:")
    readonly property bool mediaMode: shownMode === "media"
    property QtObject trayItem: null
    property real contentFade: 1               // new content fades in when the panel moves to another icon
    readonly property real contentOpacity: Math.max(0, Math.min(1, (dh / targetH - 0.14) / 0.68)) * contentFade
    NumberAnimation { id: swap; target: pop; property: "contentFade"; from: 0; to: 1; duration: Theme.ms(220); easing.type: Easing.OutCubic }

    // Typing, dragging a slider or a pending pairing question all keep it open
    readonly property bool typing: isOpen && (sys.form !== null || (mode === "bt" && bar.bt.needsText))
    readonly property bool busy: typing || press.active || (isOpen && mode === "bt" && bar.bt.attention)
    property point lastPress
    onTypingChanged: if (typing && mode === "bt") Qt.callLater(btPanel.grabFocus)
    onBusyChanged: {
        if (busy) { bar.popups.cancelClose(); return; }
        // Qt still believes the pointer is inside after a drag that ended outside, so start tracking afresh
        if (lastPress.x < 0 || lastPress.x > dw || lastPress.y < 0 || lastPress.y > dh) { panelHover.enabled = false; panelHover.enabled = true; }
        Qt.callLater(pop.left);          // the bar has to hear of it first, or it still holds the panel open
    }
    function left() { if (isOpen && !busy && !panelHover.hovered) bar.popups.scheduleClose(); }

    SysBackend { id: sys; kind: pop.mode }
    Timer { interval: pop.mode === "audio" ? 2200 : 4000; repeat: true; running: pop.isOpen; onTriggered: sys.refresh(pop.mode) }
    Connections {
        target: pop.bar.bt
        function onResult(ok, text) { if (pop.mode === "bt") { sys.say(text); sys.refresh("bt"); } }
    }

    onModeChanged: {
        if (mode.startsWith("tray:")) trayItem = bar.trayPending;
        sys.form = null;
        sys.message = "";
        if (mode === "") return;       // isOpen hasn't caught up at this point
        if (dh > 2 && shownMode !== mode) swap.restart();
        shownMode = mode;
        if (!bar.popupOpenedByHover) keys.forceActiveFocus();
        sys.refresh(mode);
        if (mode === "bright") Bright.look();      // the buttons of the monitor may have changed it
    }
    Connections {
        target: pop.bar
        function onPopupOpenedByHoverChanged() { if (pop.isOpen && !pop.bar.popupOpenedByHover) keys.forceActiveFocus(); }
    }

    // --- Shape ---
    readonly property real targetW: mediaMode ? 312 : (trayMode ? 280 : 354)
    readonly property real targetH: mediaMode ? media.wantedHeight : Math.min(448, Math.max(trayMode ? 60 : 126, col.implicitHeight + 28))
    readonly property real targetX: {
        let x = bar.popupAnchorX - (bar.scrW - width);
        // Bluetooth and Wi-Fi sit close to the edge, so their panel leans to the left of the icon
        if (shownMode === "bt" || shownMode === "wifi") x -= targetW / 2 - 78;
        return Math.max(46 + targetW / 2, Math.min(width - bar.frameW - bar.innerR - 26 - targetW / 2, x));
    }
    Morph { id: heightM; to: pop.isOpen ? pop.targetH : 0; epsilon: 0.05; response: to > 0 ? 0.44 : 0.34; damping: to > 0 ? 0.84 : 1.0 }
    Morph { id: widthM; to: pop.targetW; epsilon: 0.05; response: 0.40; damping: 0.90; instant: pop.dh < 2 }
    Morph { id: centerM; to: pop.targetX; epsilon: 0.05; response: 0.40; damping: 0.90; instant: pop.dh < 2 }
    readonly property real dh: Math.max(0, heightM.value)
    readonly property real dw: widthM.value
    readonly property real dx: centerM.value - dw / 2
    readonly property real topY: bar.dropTopOffset
    readonly property real fillet: dh > 0.5 ? Math.min(20, dh * 0.5) : 0

    screen: bar.screen
    anchors { top: true; right: true }
    margins { top: bar.barH - bar.dropTopOffset }
    implicitWidth: 760
    implicitHeight: 500
    visible: isOpen || dh > 0
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-status-popup"
    WlrLayershell.keyboardFocus: isOpen && (!bar.popupOpenedByHover || typing) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        x: pop.dx - pop.fillet; y: pop.topY
        width: pop.isOpen ? pop.dw + 2 * pop.fillet : 0
        height: pop.isOpen ? pop.targetH : 0
    }

    MorphSurface {
        anchors.fill: parent
        bar: pop.bar
        sx: pop.bar.scrW - pop.width
        sy: pop.bar.barH - pop.bar.dropTopOffset
        edgeTop: pop.topY
        box: Qt.rect(pop.dx, -300, pop.dw, 300 + pop.topY + pop.dh)
        fillet: pop.fillet
        corner: pop.dh > 0.5 ? Math.min(20, pop.dh * 0.45, pop.dw * 0.25) : 0
        amount: Math.min(1, Math.max(0, (pop.dh - 0.5) / 20))
    }

    FocusScope {
        id: keys
        x: pop.dx; y: pop.topY
        width: pop.dw; height: pop.dh
        clip: true
        focus: pop.isOpen && !pop.bar.popupOpenedByHover
        function closeForm() { sys.form = null; keys.forceActiveFocus(); }
        Keys.onEscapePressed: if (sys.form !== null) closeForm(); else pop.bar.activePopup = ""

        // Has to be on top, or the content would swallow the press before we see it
        Item { anchors.fill: parent; z: 10; PointHandler { id: press; onPointChanged: if (active) pop.lastPress = point.position } }
        HoverHandler {
            id: panelHover
            onHoveredChanged: if (hovered) pop.bar.popups.cancelClose(); else pop.bar.popups.scheduleClose()
        }

        // Reaches the edges of the panel, so it stays outside the padded column
        MediaControls {
            id: media
            visible: pop.mediaMode
            width: pop.targetW; height: pop.dh
            bar: pop.bar
            open: pop.visible && pop.mediaMode
            opacity: pop.contentOpacity
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: 14
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            opacity: pop.contentOpacity
            visible: !pop.mediaMode

            Column {
                id: col
                width: pop.targetW - 28
                spacing: 10

                TrayMenu { visible: pop.trayMode; width: parent.width; bar: pop.bar; item: pop.trayItem; open: pop.visible && pop.trayMode; onDone: pop.bar.activePopup = "" }

                PopupHeader { visible: !pop.trayMode; width: parent.width; bar: pop.bar; sys: sys; kind: pop.shownMode }
                Text {
                    font.family: Theme.fontText; visible: sys.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: sys.message
                    color: Theme.c("#FFD166"); font.pixelSize: Theme.fsText
                }

                NetForm {
                    visible: pop.shownMode === "wifi" && form !== null
                    width: parent.width
                    bar: pop.bar
                    form: sys.form
                    onCancel: keys.closeForm()
                    onSubmit: p => sys.run(["net-join"], Tr.t("Connecting: ") + p.ssid, p)
                }
                WifiView { visible: pop.shownMode === "wifi"; width: parent.width; bar: pop.bar; sys: sys }
                BtPanel { id: btPanel; visible: pop.shownMode === "bt"; width: parent.width; bar: pop.bar; info: sys.bt; onAction: (args, hint) => sys.run(args, hint) }
                UsbView { visible: pop.shownMode === "usb"; width: parent.width; bar: pop.bar }
                UpdatesView { visible: pop.shownMode === "updates"; width: parent.width; bar: pop.bar }
                BrightView { visible: pop.shownMode === "bright"; width: parent.width; bar: pop.bar }
                BatteryView { visible: pop.shownMode === "battery"; width: parent.width; bar: pop.bar }
                AudioView { visible: pop.shownMode === "audio"; width: parent.width; bar: pop.bar; sys: sys }
            }
        }
    }
}
