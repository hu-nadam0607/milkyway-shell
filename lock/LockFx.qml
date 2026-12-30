import QtQuick
import qs.core

// Draws the lock screen's scenes (lock.frag). Used by LockView (modes 0 and 1) and LockReveal (mode 2).
Item {
    id: fx
    property real prog: 0
    property int mode: 0
    property string wall: ""        // file path
    property string shot: ""        // picture of the desktop, mode 0 only
    property color accent: Theme.accent
    property color accent2: Theme.accent
    readonly property bool wallReady: wallImg.status === Image.Ready || wallImg.status === Image.Error || wall === ""
    readonly property int wallStatus: wallImg.status
    readonly property bool shotReady: shotImg.status === Image.Ready
    signal shotLoaded()

    Image { id: wallImg; anchors.fill: parent; source: Theme.fileUrl(fx.wall); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: true }
    // Loaded synchronously: the very first frame of the lock must already be the desktop
    Image { id: shotImg; anchors.fill: parent; source: Theme.fileUrl(fx.shot); asynchronous: false; cache: false; onStatusChanged: if (status === Image.Ready) fx.shotLoaded() }
    ShaderEffectSource { id: wallSrc; sourceItem: wallImg; hideSource: true; width: 1; height: 1; opacity: 0 }
    ShaderEffectSource { id: shotSrc; sourceItem: shotImg; hideSource: true; width: 1; height: 1; opacity: 0 }

    ShaderEffect {
        anchors.fill: parent
        property var wallTex: wallSrc
        property var shotTex: shotSrc
        property real prog: fx.prog
        property real mode: fx.mode
        property real hasShot: fx.shotReady ? 1 : 0
        property size area: Qt.size(width, height)
        property color accent: fx.accent
        property color accent2: fx.accent2
        property color veil: Theme.veil
        fragmentShader: Qt.resolvedUrl("../shaders/lock.frag.qsb")
    }
}
