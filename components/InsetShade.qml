import QtQuick
import qs.core

// Draws a shape sunk into the glass: a capsule, or a capsule that runs on into a well below it.
// "origin" is where this item starts, seen from the middle of the capsule; so several windows can each draw their part of one shape.
ShaderEffect {
    property point origin: Qt.point(-width / 2, -height / 2)
    property size cap: Qt.size(width, height)
    property real radius: cap.height / 2
    property vector4d well: Qt.vector4d(0, 0, 0, 0)     // left, right, bottom, curve towards the capsule
    property real depth: 1
    property real rim: 0.2
    property color tint: Theme.accent
    property real power: 1.5 - 0.5 * Theme.day          // pale surfaces need less of it
    property real day: Theme.day
    property bool filled: Prefs.o.capFill               // off: only light and shadow
    property color ground: filled ? Theme.c("#8005070E") : "transparent"
    readonly property real edge: filled ? rim : 0
    readonly property size area: Qt.size(width, height)
    fragmentShader: Qt.resolvedUrl("../shaders/inset.frag.qsb")
}
