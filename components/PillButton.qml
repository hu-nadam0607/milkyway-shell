import QtQuick
import qs.core

Rectangle {
    id: pb
    property var bar
    property string text: ""
    property bool main: false
    property bool lit: false
    signal clicked()
    width: lbl.implicitWidth + 22; height: 28; radius: 9
    color: main ? bar.alphaColor(bar.accentColor, ma.containsMouse ? 0.6 : 0.42) : (lit ? bar.alphaColor(bar.accentColor, 0.3) : (ma.containsMouse ? Theme.c("#2AFFFFFF") : Theme.c("#16FFFFFF")))
    border.width: 1
    border.color: main || lit ? bar.alphaColor(bar.accentColor, 0.8) : Theme.c("#22FFFFFF")
    Behavior on color { ColorAnimation { duration: Theme.ms(120) } }
    Text { font.family: Theme.fontText; id: lbl; anchors.centerIn: parent; text: pb.text; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: pb.main ? Font.DemiBold : Font.Normal }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pb.clicked() }
}
