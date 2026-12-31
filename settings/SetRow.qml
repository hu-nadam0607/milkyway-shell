import QtQuick
import qs.core

// A row in Settings: planet icon, title, description, and any buttons on the right
Rectangle {
    id: sr
    property var bar
    property string icon: ""
    property string title: ""
    property string sub: ""
    property bool on: false
    property bool clickable: false
    property bool planetTop: false      // taller rows keep the icon and title at the top
    property color tone: bar.accentColor
    default property alias actions: acts.data
    signal clicked()
    width: parent ? parent.width : 0
    height: 52; radius: 14
    color: on ? bar.alphaColor(tone, ma.containsMouse && clickable ? 0.22 : 0.14) : (ma.containsMouse && clickable ? Theme.c("#1EFFFFFF") : Theme.c("#10FFFFFF"))
    border.width: 1
    border.color: on ? bar.alphaColor(tone, 0.5) : Theme.c("#16FFFFFF")
    Behavior on color { ColorAnimation { duration: Theme.ms(130) } }

    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: sr.clickable; enabled: sr.clickable; cursorShape: Qt.PointingHandCursor; onClicked: sr.clicked() }
    Rectangle {
        id: planet
        x: 10; y: sr.planetTop ? 9 : (parent.height - 34) / 2
        width: 34; height: 34; radius: 17
        color: sr.bar.alphaColor(sr.tone, sr.on ? 0.42 : 0.12)
        border.width: 1; border.color: sr.bar.alphaColor(sr.tone, sr.on ? 0.95 : 0.35)
        Text { anchors.centerIn: parent; text: sr.icon; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: sr.on ? Theme.c("#FFFFFF") : sr.tone }
    }
    Column {
        anchors.left: planet.right; anchors.leftMargin: 12
        anchors.right: acts.left; anchors.rightMargin: 10
        anchors.verticalCenter: planet.verticalCenter
        Text {
            font.family: Theme.fontText; width: parent.width; text: sr.title; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
            font.weight: sr.on ? Font.DemiBold : Font.Medium; elide: Text.ElideRight; textFormat: Text.PlainText
        }
        Text {
            font.family: Theme.fontText; width: parent.width; visible: text !== ""; text: sr.sub; color: Theme.c("#9FB2C6")
            font.pixelSize: Theme.fsText; elide: Text.ElideRight; textFormat: Text.PlainText
        }
    }
    Row { id: acts; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 8 }
}
