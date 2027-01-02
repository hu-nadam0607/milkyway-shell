import QtQuick
import qs.components
import qs.core

// A bar icon (with an optional label) whose panel opens on hover
Item {
    id: bi
    property var bar
    property string kind: ""
    property string icon: ""
    property string label: ""
    property bool lit: false
    property real labelled: 1        // 0: there is no room for the label
    readonly property real labelW: label === "" ? 0 : row.implicitWidth + 14 - 28
    property color tint: bar.accentColor
    readonly property bool open: bar.activePopup === kind
    width: 28 + labelW * labelled
    height: 28

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: height / 2
        color: bi.open ? bi.bar.alphaColor(bi.bar.accentColor, 0.24) : (zone.containsMouse ? Theme.c("#18FFFFFF") : "transparent")
        border.width: 1
        border.color: bi.open ? bi.bar.alphaColor(bi.bar.accentColor, 0.65) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.ms(130) } }
    }
    Row {
        id: row
        height: parent.height
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: (1 - bi.labelled) * (words.implicitWidth + spacing) / 2
        spacing: 5
        Glyph {
            text: bi.icon
            color: bi.open || bi.lit ? bi.tint : (zone.containsMouse ? Theme.c("#FFFFFF") : Theme.c("#A0AAB5"))
            Behavior on color { ColorAnimation { duration: Theme.ms(120) } }
        }
        Text {
            id: words
            opacity: bi.labelled
            font.family: Theme.fontText
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: bi.label; color: Theme.c("#C4D0DE"); font.pixelSize: Theme.fsText; font.weight: Font.Medium
        }
    }
    HoverZone { id: zone; bar: bi.bar; kind: bi.kind }
}
