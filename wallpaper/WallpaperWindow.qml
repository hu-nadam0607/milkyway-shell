import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.frame

// The wallpaper on one screen, with the frame's shadow on top
PanelWindow {
    id: win
    property var bar
    property var pics: Theme
    readonly property bool loaded: (Theme.wpFront === 0 ? layer1 : layer0).status === Image.Ready       // the picture that comes next
    readonly property bool broken: (Theme.wpFront === 0 ? layer1 : layer0).status === Image.Error

    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "milkyway-wallpaper"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Image {
        id: layer0; anchors.fill: parent; opacity: exact ? 0 : 1; readonly property bool exact: win.fits(this); source: Theme.fileUrl(Theme.wpSlot0)
        fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: true
    }
    Image {
        id: layer1; anchors.fill: parent; opacity: exact ? 0 : 1; readonly property bool exact: win.fits(this); source: Theme.fileUrl(Theme.wpSlot1)
        fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: true
    }
    // Pictures at screen size need no cropping; only other sizes get a cropped copy
    function fits(i) { return i.status !== Image.Ready || (i.implicitWidth === win.width && i.implicitHeight === win.height); }
    ShaderEffectSource { id: src0; sourceItem: layer0.exact ? null : layer0; hideSource: true; width: 1; height: 1; opacity: 0 }
    ShaderEffectSource { id: src1; sourceItem: layer1.exact ? null : layer1; hideSource: true; width: 1; height: 1; opacity: 0 }
    readonly property var tex0: layer0.exact ? layer0 : src0
    readonly property var tex1: layer1.exact ? layer1 : src1

    ShaderEffect {
        anchors.fill: parent
        visible: (Theme.wpFront === 0 ? layer0 : layer1).status === Image.Ready
        property var fromTex: Theme.wpFront === 0 ? win.tex0 : win.tex1
        property var toTex: Theme.wpFront === 0 ? win.tex1 : win.tex0
        property real prog: Theme.wpProg
        property real glassy: 0.0
        property real seed: Theme.wpSeed
        property size screen: Qt.size(width, height)
        property point offset: Qt.point(0, 0)
        property size area: Qt.size(width, height)
        property point origin: win.pics.wpOrigin
        property color accent: Theme.wpAccent
        property color accent2: Theme.wpAccent2
        fragmentShader: Qt.resolvedUrl("../shaders/wave.frag.qsb")
    }
    // The frame's shadow falls on the wallpaper only, never on a window
    FrameShadow { anchors.fill: parent; bar: win.bar }
}
