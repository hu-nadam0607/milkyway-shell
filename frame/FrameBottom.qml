import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core

// Bottom edge of the screen frame, between the two corners. The quick switches come out of it near the right one.
PanelWindow {
    id: fb
    required property var bar
    readonly property real inset: bar.frameW + bar.innerR
    readonly property bool tabs: !bar.plain && !bar.quickEmpty
    readonly property bool quickHovered: tabs && Prefs.o.edgeQuick && quick.hovered

    screen: bar.screen
    visible: bar.alive
    anchors { bottom: true; left: true; right: true }
    margins { left: fb.inset; right: fb.inset }
    implicitHeight: bar.plain ? bar.frameW : fb.inset      // room for the tab
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "milkyway-corner"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        y: fb.height - fb.bar.frameW
        width: fb.width; height: fb.bar.frameW
        Region { x: quick.x + 8; y: fb.height - quick.tabW; width: fb.tabs ? quick.width - 16 : 0; height: fb.tabs ? quick.tabW : 0 }
    }

    GlassBackdrop {
        y: fb.height - height
        width: parent.width; height: fb.bar.frameW
        sx: fb.inset; sy: fb.bar.scrH - fb.bar.frameW
        pics: fb.bar.pics
        screenW: fb.bar.scrW; screenH: fb.bar.scrH
    }
    Rectangle {
        y: fb.height - height
        width: parent.width; height: fb.bar.frameW
        color: fb.bar.frameColor
        Rectangle { width: parent.width; height: fb.bar.frameBorderW; color: fb.bar.frameBorderColor }
    }
    QuickTab {
        id: quick
        visible: fb.tabs
        bar: fb.bar
        width: 70; height: fb.height
        x: fb.width - width                // as close to the corner as its curve lets it
        sx: fb.inset + x
        sy: fb.bar.scrH - fb.height
    }
}
