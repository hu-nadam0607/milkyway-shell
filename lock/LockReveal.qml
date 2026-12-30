import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

// The wave that uncovers the live desktop after unlocking. Prepared underneath the lock, never takes a click.
Scope {
    id: rv
    property var bar: null
    property bool active: false

    property real prog: 0
    function prepare() { anim.stop(); rv.prog = 0; rv.active = true; guard.restart(); }
    function go() { if (rv.active && !anim.running) anim.restart(); }

    Timer { id: guard; interval: 3500; onTriggered: { anim.stop(); rv.active = false; } }
    NumberAnimation {
        id: anim
        target: rv; property: "prog"
        from: 0; to: 1
        duration: 1050
        onFinished: { rv.active = false; guard.stop(); }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: rv.active
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "milkyway-reveal"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            LockFx {
                anchors.fill: parent
                mode: 2
                prog: rv.prog
                wall: rv.active ? (Theme.wpFront === 0 ? Theme.wpSlot0 : Theme.wpSlot1) : ""
                accent: rv.bar ? rv.bar.accentColor : Theme.accent
                accent2: rv.bar ? rv.bar.accent2Color : Theme.accent
            }
        }
    }
}
