import QtQuick
import qs.components
import qs.core

// Slider for a Prefs key
SetRow {
    id: sl
    property string key: ""
    property int min: 0
    property int max: 100
    property int step: 1
    property var fmt: v => v + "%"
    readonly property int val: Prefs.o[key]
    VolumeSlider {
        width: 210; anchors.verticalCenter: parent.verticalCenter
        value: Math.round((sl.val - sl.min) / sl.step)
        maxValue: Math.round((sl.max - sl.min) / sl.step)
        accentColor: sl.bar.accentColor
        onMoved: p => Prefs.o[sl.key] = sl.min + p * sl.step
    }
    Text { font.family: Theme.fontText; width: 58; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: sl.fmt(sl.val); color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText }
}
