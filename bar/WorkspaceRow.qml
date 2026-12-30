import QtQuick
import qs.core

// The workspaces of a screen. The active one is marked by a light that travels there like a comet:
// its head sets off at once, the tail catches up, and the numbers brighten as it passes over them.
Item {
    id: wr
    property var bar
    readonly property var list: bar.workspaces
    readonly property int at: Math.max(0, list.findIndex(w => w.is_active))
    readonly property real glow: list[at] && list[at].is_focused ? 1 : 0.5        // weaker on a screen that isn't in use
    readonly property real cell: 28
    readonly property real step: cell + 4
    width: Math.max(0, list.length * step - 4)
    height: Prefs.o.capLeft && Prefs.capAny ? 20 : 24

    Morph { id: head; to: wr.at; response: 0.30; damping: 0.92 }
    Morph { id: tail; to: wr.at; response: 0.50; damping: 1.0 }
    readonly property real stretch: Math.min(1, Math.abs(head.value - tail.value))
    readonly property bool forward: head.value >= tail.value

    Repeater {
        model: wr.list.length         // a number, so that the items stay when Niri sends a new list
        Rectangle {
            id: ws
            required property int index
            readonly property var space: wr.list[index] || null
            readonly property real lit: Math.max(0, 1 - Math.abs(index - head.value))
            x: index * wr.step; width: wr.cell; height: wr.height; radius: height / 2
            color: ma.containsMouse && lit < 0.5 ? Theme.c("#18FFFFFF") : "transparent"
            border.width: 1; border.color: Theme.c("#14FFFFFF")
            Behavior on color { ColorAnimation { duration: Theme.ms(150) } }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (ws.space) wr.bar.workspaceClicked(ws.space.idx) }
        }
    }

    Rectangle {
        id: comet
        readonly property color near: wr.bar.alphaColor(wr.bar.accentColor, (0.24 + 0.16 * wr.stretch) * wr.glow)
        readonly property color far: wr.bar.alphaColor(wr.stretch > 0.01 ? wr.bar.accent2Color : wr.bar.accentColor, (0.24 - 0.20 * wr.stretch) * wr.glow)
        visible: wr.list.length > 0
        x: Math.min(head.value, tail.value) * wr.step
        width: Math.abs(head.value - tail.value) * wr.step + wr.cell
        height: wr.height; radius: height / 2
        border.width: 1; border.color: wr.bar.alphaColor(wr.bar.accentColor, (0.65 - 0.25 * wr.stretch) * wr.glow)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: wr.forward ? comet.far : comet.near }
            GradientStop { position: 1; color: wr.forward ? comet.near : comet.far }
        }
        // The core of the comet; only there on the way
        Rectangle {
            width: 5; height: 5; radius: 2.5
            x: wr.forward ? parent.width - 10 : 5
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.ink; opacity: 0.85 * wr.stretch; visible: opacity > 0.01
        }
    }

    Repeater {
        model: wr.list.length
        Text {
            required property int index
            readonly property real lit: Math.max(0, 1 - Math.abs(index - head.value))
            readonly property color rest: Theme.c("#7E8C9E")
            readonly property color full: Theme.c("#FFFFFF")
            font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: lit > 0.5 ? Font.Bold : Font.Medium
            x: index * wr.step; width: wr.cell; height: wr.height
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: wr.list[index] ? wr.list[index].idx : ""
            color: Qt.rgba(rest.r + (full.r - rest.r) * lit, rest.g + (full.g - rest.g) * lit, rest.b + (full.b - rest.b) * lit, 1)
        }
    }
}
