import QtQuick
import qs.core

// One line about the network or a Bluetooth device: icon, name, state and, if known, its battery
LockCard {
    property var view
    id: dc
    property string glyph: ""
    property color glyphColor: view ? view.accent : Theme.accent
    property string title: ""
    property string detail: ""
    property int battery: -1
    width: parent ? parent.width : 0
    height: 58
    Row {
        anchors.fill: parent
        anchors.leftMargin: 14; anchors.rightMargin: 14
        spacing: 12
        Text { width: 26; anchors.verticalCenter: parent.verticalCenter; text: dc.glyph; font.family: Theme.fontMono; font.pixelSize: 22; color: dc.glyphColor }
        Column {
            width: parent.width - 38 - (dcBat.visible ? dcBat.width + 12 : 0)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; text: dc.title; textFormat: Text.PlainText
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
            }
            Text { font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; text: dc.detail; color: Theme.c("#A7B9CE"); font.pixelSize: Theme.fsText }
        }
        Row {
            id: dcBat
            visible: dc.battery >= 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Text {
                anchors.verticalCenter: parent.verticalCenter; text: Theme.batteryIcon(dc.battery); font.family: Theme.fontMono
                font.pixelSize: Theme.fsIconL; color: Theme.batteryColor(dc.battery)
            }
            Text { font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: dc.battery + "%"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.Bold }
        }
    }
}
