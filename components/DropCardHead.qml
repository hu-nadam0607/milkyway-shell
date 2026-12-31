import QtQuick
import qs.core

// Icon, title and text at the top of a DropCard
Row {
    id: hd
    property var bar
    property string icon: ""
    property string title: ""
    property string text: ""
    width: parent ? parent.width : 0
    spacing: 14
    Rectangle {
        id: planet
        width: 46; height: 46; radius: 23
        color: hd.bar.alphaColor(hd.bar.accentColor, 0.28)
        border.width: 1; border.color: hd.bar.alphaColor(hd.bar.accentColor, 0.9)
        Text { anchors.centerIn: parent; text: hd.icon; font.family: Theme.fontMono; font.pixelSize: 24; color: Theme.c("#FFFFFF") }
    }
    Column {
        width: parent.width - planet.width - 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Text { font.family: Theme.fontText; text: hd.title; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText + 2; font.weight: Font.Bold }
        Text {
            font.family: Theme.fontText; width: parent.width; text: hd.text; color: Theme.c("#DCE7F4"); font.pixelSize: Theme.fsText
            wrapMode: Text.Wrap; maximumLineCount: 5; elide: Text.ElideRight; textFormat: Text.PlainText
        }
    }
}
