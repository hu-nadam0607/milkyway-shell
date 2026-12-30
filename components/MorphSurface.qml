import QtQuick
import qs.core

// The surface shared by everything that grows out of the bar or the frame.
Item {
    id: surf

    property var bar: null
    property real sx: 0              // where the window sits on the screen
    property real sy: 0
    property rect box: Qt.rect(0, 0, 0, 0)
    property real fillet: 0          // curve towards the frame
    property real corner: 0          // outer corner
    property real amount: 0          // 0 = hidden
    property real pulse: 0
    property real reach: bar ? bar.shadowReach : 40      // width of the shadow around it
    property real edgeLeft: -4000
    property real edgeTop: -4000
    property real edgeRight: 8000
    property real edgeBottom: 8000
    property var pics: Theme          // blurred pictures of the screen it is on
    property real screenW: bar ? bar.scrW : 2560
    property real screenH: bar ? bar.scrH : 1080
    property color c1: bar ? bar.accentColor : Theme.accent
    property color c2: bar ? bar.accent2Color : Theme.accent

    Item {
        id: glassItem
        anchors.fill: parent
        GlassBackdrop {
            anchors.fill: parent
            sx: surf.sx
            sy: surf.sy
            pics: surf.pics
            screenW: surf.screenW
            screenH: surf.screenH
        }
        Rectangle { anchors.fill: parent; color: surf.bar ? surf.bar.frameColor : Theme.glassColor }
    }
    ShaderEffectSource { id: glassSrc; sourceItem: glassItem; hideSource: true; width: 1; height: 1; opacity: 0 }

    ShaderEffect {
        anchors.fill: parent
        property var glassTex: glassSrc
        property real fillet: surf.fillet
        property real corner: surf.corner
        property real amount: surf.amount
        property real pulse: surf.pulse
        property real reach: surf.reach
        property real strength: 0.55 * Theme.shadowK * Prefs.o.shadow / 100
        property size area: Qt.size(width, height)
        property vector4d box: Qt.vector4d(surf.box.x, surf.box.y, surf.box.x + surf.box.width, surf.box.y + surf.box.height)
        property vector4d edges: Qt.vector4d(surf.edgeLeft, surf.edgeTop, surf.edgeRight, surf.edgeBottom)
        property color c1: surf.c1
        property color c2: surf.c2
        fragmentShader: Qt.resolvedUrl("../shaders/morph.frag.qsb")
    }
}
