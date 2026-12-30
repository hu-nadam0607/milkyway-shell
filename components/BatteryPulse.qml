import QtQuick
import qs.core

// A battery running low: breathes softly, with a ring spreading from it. Exists only while it's in the island.
Item {
    id: bp
    readonly property color tint: Theme.batteryColor(0)
    property real phase: 0               // 0-1, one breath
    height: width
    // A timer and not an animation: that would have the whole island drawn at every frame of the screen
    Timer { interval: 40; repeat: true; running: !Theme.lean; onTriggered: bp.phase = (bp.phase + 0.02) % 1 }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 1.5; border.color: bp.tint
        scale: 0.92 + 0.38 * bp.phase
        opacity: Theme.lean ? 0 : 0.6 * (1 - bp.phase) * Math.min(1, bp.phase * 8)
    }
    AppIcon {
        width: parent.width
        tile: true
        accent: bp.tint
        name: "Bluetooth"
        glyph: Theme.batteryLow
        opacity: Theme.lean ? 1 : 0.8 + 0.2 * Math.cos(2 * Math.PI * bp.phase)
    }
}
