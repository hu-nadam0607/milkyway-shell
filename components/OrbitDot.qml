import QtQuick
import qs.core

// The timer as a little sun with a planet: once round is the whole time. It moves with the seconds, no animation runs for it.
Item {
    id: od
    property var bar
    property real part: 0                // 0..1
    property bool still: false           // paused
    width: 18; height: 18
    readonly property real r: width / 2 - width * 0.14
    readonly property real a: 2 * Math.PI * part - Math.PI / 2
    opacity: still ? 0.55 : 1
    Rectangle { anchors.centerIn: parent; width: 2 * od.r; height: width; radius: width / 2; color: "transparent"; border.width: Math.max(1, od.width * 0.06); border.color: od.bar.alphaColor(od.bar.accentColor, 0.45) }
    Rectangle { anchors.centerIn: parent; width: od.width * 0.28; height: width; radius: width / 2; color: od.bar.accentColor }
    Rectangle {
        width: od.width * 0.34; height: width; radius: width / 2
        x: od.width / 2 + od.r * Math.cos(od.a) - width / 2
        y: od.height / 2 + od.r * Math.sin(od.a) - height / 2
        color: od.bar.accent2Color
    }
}
