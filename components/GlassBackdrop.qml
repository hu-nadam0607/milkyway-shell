import QtQuick
import qs.core

// The glass behind every surface. They all share one ready-made blurred picture (baked by GlassSlot)
// and show their own (sx, sy) cutout of it, so there is no visible seam where two of them meet.
// When the wallpaper changes, wave.frag runs the same wave across it as across the wallpaper itself.
// Opacity and blur come from Theme.glass* and nowhere else.
Item {
    id: glass

    property var pics: Theme             // the blurred pictures of the screen it is on
    property real sx: 0
    property real sy: 0
    property real screenW: 2560
    property real screenH: 1080
    property bool tinted: false
    readonly property Image front: Theme.wpFront === 0 ? img0 : img1
    readonly property Image back: Theme.wpFront === 0 ? img1 : img0
    readonly property bool ready: front.status === Image.Ready

    clip: true

    // Texture sources only, never drawn directly
    Image { id: img0; width: 1; height: 1; opacity: 0; source: glass.pics.wpGlass0 }
    Image { id: img1; width: 1; height: 1; opacity: 0; source: glass.pics.wpGlass1 }

    ShaderEffect {
        anchors.fill: parent
        visible: glass.ready && !Theme.lean
        property var fromTex: glass.front
        property var toTex: glass.back.status === Image.Ready ? glass.back : glass.front
        property real prog: Theme.wpProg
        property real glassy: 1.0
        property real seed: Theme.wpSeed
        property size screen: Qt.size(parent.screenW, parent.screenH)
        property point offset: Qt.point(parent.sx, parent.sy)
        property size area: Qt.size(width, height)
        property point origin: glass.pics.wpOrigin
        property color accent: Theme.wpAccent
        property color accent2: Theme.wpAccent2
        fragmentShader: Qt.resolvedUrl("../shaders/wave.frag.qsb")
    }

    Rectangle {
        anchors.fill: parent
        visible: glass.tinted
        color: Theme.glassColor
    }
}
