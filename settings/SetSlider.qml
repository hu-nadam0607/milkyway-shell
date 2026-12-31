import QtQuick
import qs.components
import qs.core

// Slider for a Prefs key, or for one of another "store" (see SetSwitch)
SetRow {
    id: sl
    property string key: ""
    property int min: 0
    property int max: 100
    property int step: 1
    property var fmt: v => v + "%"
    property var store: null
    readonly property int val: (store ? store.o : Prefs.o)[key] ?? min
    VolumeSlider {
        width: 210; anchors.verticalCenter: parent.verticalCenter
        value: Math.round((sl.val - sl.min) / sl.step)
        maxValue: Math.round((sl.max - sl.min) / sl.step)
        accentColor: sl.bar.accentColor
        onMoved: p => { const v = sl.min + p * sl.step; if (sl.store) sl.store.set(sl.key, v); else Prefs.o[sl.key] = v; }
    }
    Text {
        font.family: Theme.fontText; width: 58; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight
        text: sl.fmt(sl.val); color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText
    }
}
