import QtQuick
import qs.core

// From the coldest to the warmest hour of a day, on the scale of all the days shown (0..1)
Item {
    id: wb
    property real from: 0
    property real to: 1
    property color c1: Theme.accent
    property color c2: Theme.accent
    height: 18
    Rectangle { width: parent.width; height: 2; radius: 1; anchors.verticalCenter: parent.verticalCenter; color: Theme.c("#26FFFFFF") }
    Rectangle {
        x: wb.width * wb.from; width: Math.max(4, wb.width * (wb.to - wb.from)); height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.rgba(wb.c1.r, wb.c1.g, wb.c1.b, 0.15) } GradientStop { position: 1; color: wb.c2 } }
    }
    Rectangle { x: wb.width * wb.to - 4; width: 8; height: 8; radius: 4; color: Theme.c("#FFFFFF"); anchors.verticalCenter: parent.verticalCenter }
}
