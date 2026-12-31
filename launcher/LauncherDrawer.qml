import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core

PanelWindow {
    id: launchWin

    required property var bar

    screen: launchWin.bar.screen
    anchors {
        top: true
        left: true
    }
    margins {
        top: launchWin.bar.barH - launchWin.bar.dropTopOffset
    }
    implicitWidth: 520
    implicitHeight: 500
    visible: launchWin.bar.launcherOpen || launchWin.p > 0
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-launcher"
    WlrLayershell.keyboardFocus: launchWin.bar.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Fixed input region: takes clicks as soon as it opens, lets everything through once closed
    mask: Region {
        x: 0
        y: launchWin.topY
        width: launchWin.bar.launcherOpen ? launchWin.bar.frameW + launchWin.targetW : 0
        height: launchWin.bar.launcherOpen ? launchWin.targetH : 0
    }

    readonly property bool hovered: drawerHover.hovered
    HoverHandler { id: drawerHover }

    readonly property real openProg: openM.value
    readonly property bool moving: openM.clock.running
    Morph { id: openM; to: launchWin.bar.launcherOpen ? 1.0 : 0.0; response: to > 0 ? 0.44 : 0.34; damping: to > 0 ? 0.84 : 1.0 }

    readonly property real p: Math.max(0.0, launchWin.openProg)
    readonly property real targetW: 420
    readonly property real targetH: Math.min(430, launcher.implicitHeight + 24)
    readonly property real animH: heightM.value
    Morph { id: heightM; to: launchWin.targetH; epsilon: 0.05; response: 0.34; damping: 0.92; instant: launchWin.openProg < 0.02 }
    readonly property real dw: launchWin.bar.innerR + (launchWin.targetW - launchWin.bar.innerR) * launchWin.p
    readonly property real dh: launchWin.animH * launchWin.p
    readonly property real srBot: launchWin.bar.innerR
    readonly property real srTop: Math.min(18, launchWin.dw * 0.45, launchWin.dh * 0.45)
    readonly property real br: Math.max(0, Math.min(18, launchWin.dw - launchWin.bar.innerR, launchWin.dh * 0.45))
    // Mirror image of the power menu, hence the right-hand coordinates
    readonly property real rightEdge: launchWin.width - launchWin.bar.frameW
    readonly property real lx: launchWin.rightEdge - launchWin.dw
    readonly property real topY: launchWin.bar.dropTopOffset


    function focusLauncher() { launcher.resetAndFocus(); }



    MorphSurface {
        anchors.fill: parent
        bar: launchWin.bar
        sx: 0
        sy: launchWin.bar.barH - launchWin.bar.dropTopOffset
        edgeTop: launchWin.topY
        edgeLeft: launchWin.bar.frameW
        box: Qt.rect(-300, -300, 300 + launchWin.bar.frameW + launchWin.dw, 300 + launchWin.topY + launchWin.dh)
        fillet: launchWin.srTop
        corner: launchWin.br
        amount: Math.min(1, Math.max(0, (launchWin.dh - 0.5) / 20))
    }

    Item {
        id: launchHit
        x: launchWin.bar.frameW
        y: launchWin.topY
        width: launchWin.dw
        height: launchWin.dh
        clip: true
        z: 3

        AppLauncher {
            id: launcher
            x: 12
            y: 12
            width: launchWin.targetW - 24
            open: launchWin.bar.launcherOpen
            niri: launchWin.bar.niriState
            accent: launchWin.bar.accentColor
            accent2: launchWin.bar.accent2Color
            opacity: Math.max(0.0, Math.min(1.0, (launchWin.openProg - 0.12) / 0.7))
            visible: opacity > 0.01
            onRequestClose: if (launchWin.bar.launcherOpen) launchWin.bar.toggleLauncherRequested()
        }
    }
}
