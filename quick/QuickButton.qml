import QtQuick
import qs.core

// One switch of the quick panel: filled with the accent colour while on
Rectangle {
    id: qb
    property var bar
    property string icon: ""
    property bool on: false
    property bool dim: false
    signal clicked()

    width: 60; height: 60; radius: 16
    opacity: dim ? 0.4 : 1
    color: on ? bar.alphaColor(bar.accentColor, ma.containsMouse ? 0.42 : 0.30) : (ma.containsMouse ? Theme.c("#24FFFFFF") : Theme.c("#14FFFFFF"))
    border.width: 1
    border.color: on ? bar.alphaColor(bar.accentColor, 0.8) : (ma.containsMouse ? bar.alphaColor(bar.accentColor, 0.5) : Theme.c("#1EFFFFFF"))
    scale: ma.pressed ? 0.94 : 1
    Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
    Behavior on border.color { ColorAnimation { duration: Theme.ms(160) } }
    Behavior on scale { NumberAnimation { duration: Theme.ms(80) } }

    Text {
        anchors.centerIn: parent
        text: qb.icon
        font.family: Theme.fontMono; font.pixelSize: 28
        color: qb.on ? Theme.c("#FFFFFF") : Theme.c("#9FB2C6")
        Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: qb.clicked() }
}
