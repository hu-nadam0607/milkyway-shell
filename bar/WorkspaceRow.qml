import QtQuick
import qs.core

Row {
    id: wr
    property var bar
    spacing: 5
    Repeater {
        model: wr.bar.workspaces
        Rectangle {
            id: ws
            required property var modelData
            readonly property bool current: modelData.is_active
            readonly property real glow: modelData.is_focused ? 1 : 0.5        // weaker on a screen that isn't in use
            width: current ? 31 : 26
            height: Prefs.o.capLeft ? 20 : 24
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            color: current ? wr.bar.alphaColor(wr.bar.accentColor, 0.24 * glow) : (ma.containsMouse ? Theme.c("#18FFFFFF") : "transparent")
            border.width: 1
            border.color: current ? wr.bar.alphaColor(wr.bar.accentColor, 0.65 * glow) : Theme.c("#14FFFFFF")
            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }
            Text {
                font.family: Theme.fontText
                anchors.centerIn: parent
                text: ws.modelData.idx
                color: ws.current ? Theme.c("#FFFFFF") : Theme.c("#7E8C9E")
                font.pixelSize: Theme.fsText
                font.weight: ws.current ? Font.Bold : Font.Medium
            }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wr.bar.workspaceClicked(ws.modelData.idx) }
        }
    }
}
