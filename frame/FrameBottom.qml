import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components

// Bottom edge of the screen frame, between the two corners
PanelWindow {
    id: fb
    required property var bar
    readonly property real inset: bar.frameW + bar.innerR

    screen: bar.screen
    visible: bar.alive
    anchors { bottom: true; left: true; right: true }
    margins { left: fb.inset; right: fb.inset }
    implicitHeight: bar.frameW
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "milkyway-corner"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    GlassBackdrop {
        width: parent.width; height: fb.bar.frameW
        sx: fb.inset; sy: fb.bar.scrH - fb.bar.frameW
        pics: fb.bar.pics
        screenW: fb.bar.scrW; screenH: fb.bar.scrH
    }
    Rectangle {
        width: parent.width; height: fb.bar.frameW
        color: fb.bar.frameColor
        Rectangle { width: parent.width; height: fb.bar.frameBorderW; color: fb.bar.frameBorderColor }
    }
}
