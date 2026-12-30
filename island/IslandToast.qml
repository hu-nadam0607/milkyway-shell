import QtQuick
import qs.core

// A fresh notification, shown in the island for a few seconds
Item {
    id: it
    property var bar
    property bool shown: false
    // Long lines, such as the path of a screenshot, get a wider island
    implicitWidth: Math.max(420, Math.min(640, Math.ceil(Math.max(bodyT.implicitWidth, starT.implicitWidth + appT.implicitWidth + sumT.implicitWidth + 12)) + 88))
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Theme.ms(150); easing.type: Easing.OutCubic } }

    Item {
        x: 18; y: 15; width: 38; height: 38
        Rectangle { anchors.fill: parent; radius: 11; color: it.bar.alphaColor(it.bar.accentColor, 0.22) }
        Image { id: icon; anchors.fill: parent; anchors.margins: 6; source: it.bar.notifIcon.length > 2 ? it.bar.notifIcon : ""; sourceSize: Qt.size(52, 52); fillMode: Image.PreserveAspectFit; asynchronous: true; visible: status === Image.Ready }
        Text { anchors.centerIn: parent; visible: !icon.visible; text: it.bar.notifIcon.length === 2 ? it.bar.notifIcon : "󰂚"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL; color: it.bar.accentColor }
    }
    Column {
        x: 66; y: 12
        width: parent.width - 86
        spacing: 3
        Row {
            width: parent.width
            spacing: 6
            Text { font.family: Theme.fontText; id: starT; text: "✦"; color: it.bar.accentColor; font.pixelSize: Theme.fsText }
            Text { font.family: Theme.fontText; id: appT; text: it.bar.notifApp; color: it.bar.accentColor; font.pixelSize: Theme.fsText; font.bold: true }
            Text { font.family: Theme.fontText; id: sumT; width: parent.width - starT.width - appT.width - 12; elide: Text.ElideRight; text: "•  " + it.bar.notifSummary; color: Theme.textPrimary; font.pixelSize: Theme.fsText; font.bold: true }
        }
        Text { font.family: Theme.fontText; id: bodyT; width: parent.width; visible: text !== ""; text: it.bar.notifBody; color: Theme.textSecondary; font.pixelSize: Theme.fsText; elide: Text.ElideRight; maximumLineCount: 1 }
    }
}
