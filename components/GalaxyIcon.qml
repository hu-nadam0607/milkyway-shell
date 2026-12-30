import QtQuick
import qs.core

// Spiral galaxy icon. Rests by default, turns slowly while "lively".
Item {
    id: g
    property color c1: Theme.accent
    property color c2: Theme.accent
    property bool lively: false
    property real spin: 0
    property real glow: lively ? 1 : 0
    // Eases in and out of the rotation
    property real speed: lively && !Theme.lean ? 1.5 : 0
    Behavior on glow { NumberAnimation { duration: Theme.ms(220) } }
    Behavior on speed { NumberAnimation { duration: Theme.ms(700); easing.type: Easing.OutCubic } }
    FrameAnimation { running: g.speed > 0.001; onTriggered: g.spin = (g.spin + g.speed * Math.min(0.034, frameTime)) % (2 * Math.PI) }

    scale: lively ? 1.12 : 1
    Behavior on scale { NumberAnimation { duration: Theme.ms(260); easing.type: Easing.OutBack } }

    ShaderEffect {
        anchors.fill: parent
        property real spin: g.spin
        property real glow: g.glow
        property real px: Math.max(1, width * Screen.devicePixelRatio)
        property color c1: g.c1
        property color c2: g.c2
        property color ink: Theme.ink
        fragmentShader: Qt.resolvedUrl("../shaders/galaxy.frag.qsb")
    }
}
