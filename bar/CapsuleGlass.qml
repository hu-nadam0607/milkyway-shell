import QtQuick
import qs.core

// The look shared by every capsule on the bar, the closed island included. Change it here and all of them follow.
// It is sunk into the bar, unless that is switched off in Settings. What it holds keeps its volume: drawn together it gets deeper, stretched it gets shallower.
Item {
    id: cg
    property var bar
    property bool hot: false         // pointer on it, or its panel is open
    property real pulse: 0           // 0-1, flash on a workspace switch
    property real rest: width        // its width when nothing is open
    property real lit: hot ? 0.55 : 0.20
    Behavior on lit { NumberAnimation { duration: Theme.ms(180) } }
    readonly property real depth: Math.max(0.55, Math.min(1.75, Math.pow(rest / Math.max(1, width), 0.8))) + (lit - 0.20) * 0.7

    readonly property real rim: Math.max(lit, 0.4 * Math.min(1, pulse * 100) + pulse * 0.6)

    Rectangle {
        visible: !Prefs.o.capSunk
        anchors.fill: parent
        radius: height / 2
        color: Theme.c("#8005070E")
        border.width: 1
        border.color: cg.bar.alphaColor(cg.bar.accentColor, cg.rim)
    }
    ShaderEffect {
        visible: Prefs.o.capSunk
        readonly property real margin: 4
        anchors.fill: parent
        anchors.margins: -margin
        property real depth: cg.depth
        property real power: 1.5 - 0.5 * Theme.day       // pale surfaces need less of it
        property real day: Theme.day
        property real rim: cg.rim
        property size area: Qt.size(width, height)
        property color ground: Theme.c("#8005070E")
        property color tint: cg.bar.accentColor
        fragmentShader: Qt.resolvedUrl("../shaders/inset.frag.qsb")
    }
}
