import QtQuick
import qs.components
import qs.core

// A row that unfolds its choices when clicked: options = [{ v: value, t: label }]
Rectangle {
    id: pk
    property var bar
    property string icon: ""
    property string title: ""
    property string sub: ""
    property var options: []
    property var value
    property bool unfolded: false
    signal toggled()
    signal picked(var v)
    width: parent ? parent.width : 0
    height: 52 + (unfolded ? choices.height + 14 : 0)
    Behavior on height { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
    radius: 14; clip: true
    color: Theme.c("#10FFFFFF"); border.width: 1; border.color: unfolded ? bar.alphaColor(bar.accentColor, 0.5) : Theme.c("#16FFFFFF")
    SetRow {
        bar: pk.bar; icon: pk.icon; title: pk.title; sub: pk.sub
        color: "transparent"; border.width: 0
        clickable: true
        onClicked: pk.toggled()
        Text {
            anchors.verticalCenter: parent.verticalCenter; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; text: "󰅀"
            color: Theme.c("#9FB2C6"); rotation: pk.unfolded ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
        }
    }
    Flow {
        id: choices
        x: 56; y: 54; width: parent.width - 70
        visible: pk.height > 53
        spacing: 7
        Repeater {
            model: pk.options
            PillButton { required property var modelData; bar: pk.bar; text: modelData.t; lit: pk.value === modelData.v; onClicked: pk.picked(modelData.v) }
        }
    }
}
