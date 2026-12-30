import QtQuick
import qs.core

// The look shared by every capsule on the bar, the closed island included. Change it here and all of them follow.
// Two switches in Settings make it: "capFill" gives it ground and edge, "capSunk" depth. With neither there is nothing to see.
// Sunk, what it holds keeps its volume: drawn together it gets deeper, stretched it gets shallower.
Item {
    id: cg
    property var bar
    property color tint: bar ? bar.accentColor : Theme.accent
    property real radius: height / 2
    property vector4d well: Qt.vector4d(0, 0, 0, 0)      // see InsetShade
    property bool hot: false         // pointer on it, or its panel is open
    property real pulse: 0           // 0-1, flash on a workspace switch
    property real rest: width        // its width when nothing is open
    property real lit: hot ? 0.55 : 0.20
    Behavior on lit { NumberAnimation { duration: Theme.ms(180) } }
    readonly property real depth: Math.max(0.55, Math.min(1.75, Math.pow(rest / Math.max(1, width), 0.8))) + (lit - 0.20) * 0.7

    readonly property real rim: Math.max(lit, 0.4 * Math.min(1, pulse * 100) + pulse * 0.6)

    Rectangle {
        visible: Prefs.o.capFill && !Prefs.o.capSunk
        anchors.fill: parent
        radius: cg.radius
        color: Theme.c("#8005070E")
        border.width: 1
        border.color: Qt.rgba(cg.tint.r, cg.tint.g, cg.tint.b, cg.rim)
    }
    InsetShade {
        readonly property real margin: 4
        visible: Prefs.o.capSunk
        anchors.fill: parent
        anchors.margins: -margin
        cap: Qt.size(cg.width, cg.height)
        radius: cg.radius
        well: cg.well
        depth: cg.depth
        rim: cg.rim
        tint: cg.tint
    }
}
