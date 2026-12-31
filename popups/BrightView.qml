import QtQuick
import Quickshell
import qs.components
import qs.core

// A slider for every screen whose brightness can be told
Column {
    id: bv
    property var bar
    spacing: 9

    Repeater {
        model: Bright.able
        Column {
            id: one
            required property string modelData
            readonly property var screen: Quickshell.screens.find(s => s.name === modelData) || null
            readonly property int level: Bright.levels[modelData] ?? 0
            width: bv.width
            spacing: 7
            Text {
                font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                text: one.screen && one.screen.model !== "" ? one.screen.model + "  •  " + one.modelData : one.modelData
                color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
            }
            Row {
                width: parent.width
                spacing: 10
                Glyph { anchors.verticalCenter: parent.verticalCenter; text: Bright.icon(one.level); color: bv.bar.accentColor }
                VolumeSlider {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 80
                    maxValue: 100; value: one.level; accentColor: bv.bar.accentColor
                    onMoved: pct => Bright.set(one.modelData, pct)
                }
                Text {
                    font.family: Theme.fontText; width: 40; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight
                    text: one.level + "%"; color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                }
            }
        }
    }
}
