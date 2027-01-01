import QtQuick
import qs.core

Rectangle {
    id: pb
    property var bar
    property string text: ""
    property bool main: false
    property bool lit: false
    property real most: 10000        // no wider than this; a longer text is cut
    signal clicked()
    readonly property real natural: Math.ceil(lbl.implicitWidth) + 22
    width: Math.min(most, natural); height: 28; radius: 9
    color: main ? bar.alphaColor(bar.accentColor, ma.containsMouse ? 0.6 : 0.42) : (lit ? bar.alphaColor(bar.accentColor, 0.3) : (ma.containsMouse ? Theme.c("#2AFFFFFF") : Theme.c("#16FFFFFF")))
    border.width: 1
    border.color: main || lit ? bar.alphaColor(bar.accentColor, 0.8) : Theme.c("#22FFFFFF")
    Behavior on color { ColorAnimation { duration: Theme.ms(120) } }
    Text { font.family: Theme.fontText; id: lbl; anchors.centerIn: parent; width: Math.min(implicitWidth, pb.width - 16); elide: Text.ElideRight; textFormat: Text.PlainText; text: pb.text; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: pb.main ? Font.DemiBold : Font.Normal }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pb.clicked() }
}
