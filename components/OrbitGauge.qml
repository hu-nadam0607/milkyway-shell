import QtQuick
import qs.core

ShaderEffect {
    property var bar
    property real p1: -1
    property real p2: -1
    property real p3: -1
    property real spin: 0
    property real px: width
    property real tail: 0
    property color c1: bar.accentColor
    property color c2: bar.accent2Color
    height: width
    property color ink: Theme.ink
    fragmentShader: Qt.resolvedUrl("../shaders/gauge.frag.qsb")
}
