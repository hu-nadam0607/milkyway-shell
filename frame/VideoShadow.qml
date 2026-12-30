import QtQuick
import Quickshell
import Quickshell.Wayland

// The frame's shadow over a video wallpaper: one strip per side, between the video and the windows.
// Only as big as the shadow itself; a single window over the whole screen would take many times the memory.
Variants {
    id: vs
    required property var bar
    readonly property real r: bar.shadowReach
    readonly property real w: bar.scrW - 2 * bar.frameW
    readonly property real h: bar.scrH - bar.barH - bar.frameW
    model: ["top", "bottom", "left", "right"]

    PanelWindow {
        id: strip
        required property string modelData
        readonly property bool flat: modelData === "top" || modelData === "bottom"
        readonly property real sx: vs.bar.frameW + (modelData === "right" ? vs.w - vs.r : 0)
        readonly property real sy: vs.bar.barH + (modelData === "bottom" ? vs.h - vs.r : (flat ? 0 : vs.r))

        screen: vs.bar.screen
        anchors { top: true; left: true }
        margins { left: strip.sx; top: strip.sy }
        implicitWidth: flat ? vs.w : vs.r
        implicitHeight: flat ? vs.r : vs.h - 2 * vs.r
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "milkyway-shadow"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        FrameShadow { anchors.fill: parent; bar: vs.bar; sx: strip.sx; sy: strip.sy }
    }
}
