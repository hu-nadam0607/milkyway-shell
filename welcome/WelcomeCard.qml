import QtQuick
import qs.core

// One group of shortcuts: what it does on the left, the keys on the right
Rectangle {
    id: card
    required property var modelData
    property var bar
    property var txt
    height: col.implicitHeight + 28
    radius: 16
    color: Theme.c("#10FFFFFF")
    border.width: 1; border.color: Theme.c("#16FFFFFF")

    Column {
        id: col
        x: 16; y: 14
        width: parent.width - 32
        spacing: 9
        Row {
            spacing: 9
            bottomPadding: 3
            Text { text: card.modelData.icon; color: card.bar.accentColor; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; anchors.verticalCenter: name.verticalCenter }
            Text { font.family: Theme.fontText; id: name; text: card.modelData.name; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText + 1; font.weight: Font.Bold }
        }
        Repeater {
            model: card.modelData.rows
            Item {
                id: line
                required property var modelData
                width: col.width; height: 26
                Text {
                    font.family: Theme.fontText
                    anchors.left: parent.left; anchors.right: keys.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                    text: line.modelData.d; color: Theme.c("#DCE6F2"); font.pixelSize: Theme.fsText; elide: Text.ElideRight
                }
                Row {
                    id: keys
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Repeater {
                        model: line.modelData.k
                        Rectangle {
                            id: cap
                            required property string modelData
                            required property int index
                            readonly property bool mouse: line.modelData.mouse === true && index > 0
                            width: Math.max(26, capText.implicitWidth + 14); height: 24; radius: 7
                            color: index === 0 ? card.bar.alphaColor(card.bar.accentColor, 0.22) : Theme.c("#1AFFFFFF")
                            border.width: 1; border.color: index === 0 ? card.bar.alphaColor(card.bar.accentColor, 0.55) : Theme.c("#2CFFFFFF")
                            Text {
                                font.family: Theme.fontText
                                id: capText
                                anchors.centerIn: parent
                                text: cap.mouse ? (cap.modelData === "L" ? card.txt.left : card.txt.right) : cap.modelData
                                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText - 1
                            }
                        }
                    }
                }
            }
        }
    }
}
