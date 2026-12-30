import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

// A question that needs an answer: unfolds from the middle of the bar over a dimmed desktop and takes the keyboard.
// Make it when it's needed, set "open", and drop it when "gone" comes.
PanelWindow {
    id: win
    required property var bar
    property bool open: false
    property real targetW: 460
    default property alias content: body.data
    signal appeared()                       // on screen, time to take the focus
    signal dismissed()
    signal confirmed()
    signal beside()                      // clicked next to it
    signal gone()

    property bool up: false
    Timer { interval: 60; running: true; onTriggered: { win.up = true; win.appeared(); } }      // start moving once the window is there
    readonly property bool shown: open && up
    readonly property real targetH: body.implicitHeight + 44
    Morph { id: openM; to: win.shown ? 1 : 0; response: to > 0 ? 0.48 : 0.34; damping: to > 0 ? 0.84 : 1.0 }
    Morph { id: wideM; to: win.shown ? 1 : 0; response: to > 0 ? 0.38 : 0.40; damping: to > 0 ? 0.90 : 1.0 }
    readonly property real p: Math.max(0, openM.value)
    readonly property real dw: 150 + (targetW - 150) * Math.max(0, wideM.value)
    readonly property real dh: targetH * p
    onPChanged: if (p === 0 && !open) win.gone()
    onOpenChanged: if (!open && p === 0) win.gone()

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { width: win.open ? win.width : 0; height: win.open ? win.height : 0 }

    Rectangle { anchors.fill: parent; anchors.topMargin: win.bar.barH; color: "#000000"; opacity: 0.45 * Math.min(1, win.p) }
    MouseArea { anchors.fill: parent; onClicked: win.beside() }

    MorphSurface {
        anchors.fill: parent
        bar: win.bar
        edgeTop: win.bar.barH
        box: Qt.rect((win.width - win.dw) / 2, -300, win.dw, 300 + win.bar.barH + win.dh)
        fillet: Math.min(22, win.dh * 0.5)
        corner: Math.min(24, win.dh * 0.45)
        amount: Math.min(1, Math.max(0, (win.dh - 0.5) / 20))
    }

    FocusScope {
        x: (win.width - win.dw) / 2; y: win.bar.barH
        width: win.dw; height: win.dh
        clip: true
        focus: true
        Keys.onEscapePressed: win.dismissed()
        Keys.onReturnPressed: win.confirmed()
        Keys.onEnterPressed: win.confirmed()
        Column {
            id: body
            x: (win.dw - win.targetW) / 2 + 24; y: 22
            width: win.targetW - 48
            spacing: 14
            opacity: Math.max(0, Math.min(1, (win.p - 0.3) / 0.6))
        }
    }
}
