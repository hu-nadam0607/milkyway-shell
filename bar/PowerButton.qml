import QtQuick
import qs.core

Item {
    id: pb
    property var bar
    readonly property alias hovered: hover.hovered
    width: 28; height: 28

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: height / 2
        color: pb.bar.powerMenuOpen ? Qt.rgba(1, 0.36, 0.44, 0.24) : (pb.hovered ? Theme.c("#18FFFFFF") : "transparent")
        border.width: 1
        border.color: pb.bar.powerMenuOpen ? Qt.rgba(1, 0.36, 0.44, 0.65) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.ms(150) } }
        Behavior on border.color { ColorAnimation { duration: Theme.ms(150) } }
    }
    Text {
        anchors.centerIn: parent
        text: "󰐥"
        font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL
        color: pb.bar.powerMenuOpen ? Theme.c("#FF6B7A") : (pb.hovered ? Theme.c("#FFFFFF") : Theme.c("#E6F4FF"))
        Behavior on color { ColorAnimation { duration: Theme.ms(150) } }
    }
    // Listens over the full height of the bar, right into the corner of the screen
    Item {
        x: -4
        y: -(pb.bar.barH - parent.height) / 2
        width: parent.width + 4 + 16
        height: pb.bar.barH
        HoverHandler { id: hover }
        TapHandler { enabled: !Prefs.o.edgePower; onTapped: pb.bar.togglePowerRequested() }
    }
}
