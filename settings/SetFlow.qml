import QtQuick
import qs.components
import qs.core

// Heading with as many buttons under it as needed: options = [{ v: value, t: label }]
Rectangle {
    id: sf
    property var bar
    property string icon: ""
    property string title: ""
    property var options: []
    property var value
    signal picked(var v)
    width: parent ? parent.width : 0
    height: body.implicitHeight + 24
    radius: 14
    color: Theme.c("#10FFFFFF"); border.width: 1; border.color: Theme.c("#16FFFFFF")
    Column {
        id: body
        x: 16; y: 12; width: parent.width - 32
        spacing: 9
        Row {
            spacing: 9
            Text { font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; text: sf.icon; color: sf.bar.accentColor }
            Text { font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: sf.title; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.Medium }
        }
        Flow {
            width: parent.width
            spacing: 7
            Repeater {
                model: sf.options
                PillButton { required property var modelData; bar: sf.bar; text: modelData.t; lit: sf.value === modelData.v; onClicked: sf.picked(modelData.v) }
            }
        }
    }
}
