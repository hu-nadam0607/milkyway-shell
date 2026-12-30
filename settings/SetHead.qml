import QtQuick
import qs.core

Row {
    property var bar
    property string text: ""
    property color tone: bar.accentColor
    spacing: 7
    Text { font.family: Theme.fontText; text: "✦"; color: parent.tone; font.pixelSize: Theme.fsText }
    Text { font.family: Theme.fontText; text: parent.text; color: Theme.c("#D6E2EF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
}
